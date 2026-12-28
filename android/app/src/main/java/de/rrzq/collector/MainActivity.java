package de.rrzq.collector;

import android.app.Activity;
import android.content.*;
import android.graphics.*;
import android.net.Uri;
import android.os.*;
import android.provider.MediaStore;
import android.security.keystore.*;
import android.util.AtomicFile;
import android.util.Base64;
import android.view.*;
import android.webkit.*;
import androidx.core.content.FileProvider;
import java.io.*;
import java.net.*;
import java.nio.file.Files;
import java.security.KeyStore;
import java.util.*;
import java.util.concurrent.*;
import javax.crypto.*;
import javax.crypto.spec.GCMParameterSpec;
import org.json.JSONObject;
import static java.nio.charset.StandardCharsets.UTF_8;

public class MainActivity extends Activity {
    private WebView web;
    private SharedPreferences prefs;
    private final ExecutorService worker = Executors.newSingleThreadExecutor();
    private Uri camera;
    private static final String ORIGIN="https://collector.invalid/";
    private static final int LIMIT=5*1024*1024;

    private void js(String script) {
        runOnUiThread(() -> { if (!isDestroyed()) web.evaluateJavascript(script,null); });
    }
    private void back() {
        web.evaluateJavascript("window.back && back()", result -> {
            if (!"true".equals(result)) finish();
        });
    }
    @Override public void onBackPressed(){ back(); }
    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        prefs=getSharedPreferences("private",MODE_PRIVATE);
        web=new WebView(this);
        web.setBackgroundColor(0xfffaf4e5);
        android.widget.FrameLayout root=new android.widget.FrameLayout(this);
        root.setBackgroundColor(0xfffaf1de);
        root.addView(web);
        setContentView(root);
        root.setSystemUiVisibility(View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR|View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR);
        if(Build.VERSION.SDK_INT>=30){
            getWindow().setDecorFitsSystemWindows(false);
            root.setOnApplyWindowInsetsListener((v,w)->{
                android.graphics.Insets i=w.getInsets(WindowInsets.Type.systemBars()|WindowInsets.Type.displayCutout()|WindowInsets.Type.ime());
                v.setPadding(i.left,i.top,i.right,i.bottom);
                return WindowInsets.CONSUMED;
            });
        }
        if(Build.VERSION.SDK_INT>=33)
            getOnBackInvokedDispatcher().registerOnBackInvokedCallback(0,this::back);
        WebSettings settings=web.getSettings();
        settings.setAllowFileAccess(false);
        settings.setAllowContentAccess(false);
        settings.setJavaScriptEnabled(true);
        settings.setBuiltInZoomControls(true);
        settings.setDisplayZoomControls(false);
        settings.setCacheMode(WebSettings.LOAD_NO_CACHE);
        web.setWebChromeClient(new WebChromeClient(){
            private boolean dialog(String message,JsResult result,boolean confirm){
                android.app.AlertDialog.Builder builder=new android.app.AlertDialog.Builder(MainActivity.this)
                    .setTitle("Collector").setMessage(message)
                    .setPositiveButton(android.R.string.ok,(d,i)->result.confirm())
                    .setOnCancelListener(d->result.cancel());
                if(confirm)builder.setNegativeButton(android.R.string.cancel,(d,i)->result.cancel());
                builder.show();
                return true;
            }
            @Override public boolean onJsAlert(WebView view,String url,String message,JsResult result){return dialog(message,result,false);}
            @Override public boolean onJsConfirm(WebView view,String url,String message,JsResult result){return dialog(message,result,true);}
        });
        web.setWebViewClient(new WebViewClient(){
            @Override public boolean shouldOverrideUrlLoading(WebView w,WebResourceRequest r){ return true; }
            @Override public WebResourceResponse shouldInterceptRequest(WebView w,WebResourceRequest r){
                String url=r.getUrl().toString();
                try {
                    if(url.startsWith(ORIGIN)){
                        String path=r.getUrl().getLastPathSegment();
                        if(path.endsWith(".jpeg"))
                            return new WebResourceResponse("image/jpeg",null,new FileInputStream(photo(path.substring(0,path.length()-5))));
                        String mime=path.endsWith(".js")?"application/javascript":path.endsWith(".css")?"text/css":path.endsWith(".html")?"text/html":path.endsWith(".png")?"image/png":"image/jpeg";
                        return new WebResourceResponse(mime,"UTF-8",getAssets().open(path));
                    }
                } catch(Exception ignored){}
                return new WebResourceResponse("text/plain","UTF-8",null);
            }
        });
        web.addJavascriptInterface(new Bridge(),"Device");
        web.loadUrl(ORIGIN+"index.html");
    }
    @Override public void onResume(){super.onResume();js("window.activate && activate()");}
    @Override public void onDestroy(){worker.shutdownNow();web.destroy();super.onDestroy();}
    private File photo(String id){
        if(!id.matches("[0-9A-Fa-f-]{36}")) throw new IllegalArgumentException();
        return new File(getFilesDir(),id+".jpg");
    }
    private void write(File file,byte[] bytes) throws IOException {
        AtomicFile target=new AtomicFile(file);
        FileOutputStream out=target.startWrite();
        try {out.write(bytes);target.finishWrite(out);}
        catch(IOException e){target.failWrite(out);throw e;}
    }
    private synchronized SecretKey secret() throws Exception {
        KeyStore store=KeyStore.getInstance("AndroidKeyStore");
        store.load(null);
        if(store.containsAlias("collector"))return (SecretKey)store.getKey("collector",null);
        KeyGenerator g=KeyGenerator.getInstance("AES","AndroidKeyStore");
        g.init(new KeyGenParameterSpec.Builder("collector",KeyProperties.PURPOSE_ENCRYPT|KeyProperties.PURPOSE_DECRYPT)
            .setBlockModes("GCM").setEncryptionPaddings("NoPadding").build());
        return g.generateKey();
    }
    private String key() throws Exception {
        Cipher c=Cipher.getInstance("AES/GCM/NoPadding");
        c.init(Cipher.DECRYPT_MODE,secret(),new GCMParameterSpec(128,Base64.decode(prefs.getString("iv",""),0)));
        return new String(c.doFinal(Base64.decode(prefs.getString("key",""),0)),UTF_8);
    }
    public class Bridge {
        @JavascriptInterface public boolean isAndroidEmulator(){
            return "ranchu".equals(Build.HARDWARE) || "goldfish".equals(Build.HARDWARE);
        }
        @JavascriptInterface public String load(){
            try{return new String(new AtomicFile(new File(getFilesDir(),"data")).readFully(),UTF_8);}
            catch(FileNotFoundException e){return "";}
            catch(IOException e){return "error";}
        }
        @JavascriptInterface public boolean save(String data){
            try{write(new File(getFilesDir(),"data"),data.getBytes(UTF_8));return true;}
            catch(IOException e){return false;}
        }
        @JavascriptInterface public boolean hasKey(){return prefs.contains("key");}
        @JavascriptInterface public boolean setKey(String s){
            if(s.isEmpty())return prefs.edit().clear().commit();
            try{
                Cipher c=Cipher.getInstance("AES/GCM/NoPadding");
                c.init(Cipher.ENCRYPT_MODE,secret());
                return prefs.edit().putString("iv",Base64.encodeToString(c.getIV(),2))
                    .putString("key",Base64.encodeToString(c.doFinal(s.getBytes(UTF_8)),2)).commit();
            }catch(Exception e){return false;}
        }
        @JavascriptInterface public void site(){
            runOnUiThread(()->{try{startActivity(new Intent(Intent.ACTION_VIEW,Uri.parse("https://github.com/RRZQ-Europe/collector")));}catch(Exception ignored){}});
        }
        @JavascriptInterface public void pick(boolean take){
            runOnUiThread(()->{
                try{
                    Intent intent=new Intent(Intent.ACTION_OPEN_DOCUMENT).setType("image/*").putExtra(Intent.EXTRA_ALLOW_MULTIPLE,true);
                    if(take){
                        File dir=new File(getCacheDir(),"capture");dir.mkdirs();
                        camera=FileProvider.getUriForFile(MainActivity.this,getPackageName()+".camera",new File(dir,"camera.jpg"));
                        intent=new Intent(MediaStore.ACTION_IMAGE_CAPTURE).putExtra(MediaStore.EXTRA_OUTPUT,camera)
                            .addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION|Intent.FLAG_GRANT_READ_URI_PERMISSION);
                    }
                    startActivityForResult(intent,take?1:2);
                }catch(Exception e){js("alert('Photo source unavailable')");}
            });
        }
        @JavascriptInterface public String currency(){try{return Currency.getInstance(Locale.getDefault()).getCurrencyCode();}catch(Exception e){return "USD";}}
        @JavascriptInterface public boolean exists(String id){return photo(id).isFile();}
        @JavascriptInterface public void remove(String id){photo(id).delete();}
        @JavascriptInterface public void request(int n,String server,String path,String body){
            worker.execute(()->{
                try{
                    if(Build.VERSION.SDK_INT>=37 && checkSelfPermission(LAN)!=android.content.pm.PackageManager.PERMISSION_GRANTED && localServer(server)){
                        runOnUiThread(()->runWithNetworkPermission(n,server,path,body));
                        return;
                    }
                    String response=exchange(server,path,body);
                    js("reply("+n+",null,"+JSONObject.quote(response)+")");
                }catch(Exception e){js("reply("+n+","+JSONObject.quote(e.toString())+")");}
            });
        }
    }
    private static final String LAN="android.permission.ACCESS_LOCAL_NETWORK";
    private final List<Runnable> waitingForNetwork=new ArrayList<>();
    private boolean askingForNetwork;
    private void runWithNetworkPermission(int n,String server,String path,String body){
        if(checkSelfPermission(LAN)==android.content.pm.PackageManager.PERMISSION_GRANTED){
            new Bridge().request(n,server,path,body);
            return;
        }
        waitingForNetwork.add(()->{
            if(checkSelfPermission(LAN)==android.content.pm.PackageManager.PERMISSION_GRANTED)
                new Bridge().request(n,server,path,body);
            else js("reply("+n+",'Allow Nearby devices in Android Settings → Apps → Collector → Permissions to connect to your local server.')");
        });
        if(!askingForNetwork){
            askingForNetwork=true;
            requestPermissions(new String[]{LAN},37);
        }
    }
    @Override public void onRequestPermissionsResult(int code,String[] permissions,int[] results){
        super.onRequestPermissionsResult(code,permissions,results);
        if(code!=37)return;
        askingForNetwork=false;
        List<Runnable> jobs=new ArrayList<>(waitingForNetwork);
        waitingForNetwork.clear();
        for(Runnable job:jobs)job.run();
    }
    private boolean localServer(String server)throws Exception{
        String host=new URL(server).getHost();
        if(host.endsWith(".local"))return true;
        for(InetAddress addr:InetAddress.getAllByName(host)){
            if(addr.isSiteLocalAddress()||addr.isLinkLocalAddress()||
                (addr instanceof Inet6Address && (addr.getAddress()[0]&0xfe)==0xfc))return true;
        }
        return false;
    }
    private String exchange(String server,String path,String body)throws Exception{
        URL url=new URL(server+path);
        if(!Arrays.asList("https","http").contains(url.getProtocol())||url.getUserInfo()!=null)throw new IOException("Invalid URL");
        HttpURLConnection conn=(HttpURLConnection)url.openConnection();
        try{
            conn.setInstanceFollowRedirects(false);
            conn.setConnectTimeout(15000);conn.setReadTimeout(30000);
            boolean image=path.startsWith("/api/photos/");
            String mime=image?"image/jpeg":"application/json";
            if(!path.equals("/api/alive"))conn.setRequestProperty("X-User-Key",key());
            conn.setRequestProperty("Accept",mime);
            if(body!=null){
                byte[] data=image?Files.readAllBytes(photo(body).toPath()):body.getBytes(UTF_8);
                if(image&&data.length>LIMIT)throw new IOException("Photo exceeds 5 MB");
                conn.setRequestMethod(image?"PUT":"POST");
                conn.setDoOutput(true);conn.setFixedLengthStreamingMode(data.length);
                conn.setRequestProperty("Content-Type",mime);
                try(OutputStream out=conn.getOutputStream()){out.write(data);}
            }
            int code=conn.getResponseCode();
            if(code<200||code>=300)throw new IOException("HTTP "+code);
            if(image&&body!=null)return "";
            try(InputStream in=conn.getInputStream()){
                ByteArrayOutputStream out=new ByteArrayOutputStream();
                byte[] buf=new byte[16384];
                for(int len;(len=in.read(buf))!=-1;){
                    out.write(buf,0,len);
                    if(out.size()>(image?LIMIT:32*1024*1024))throw new IOException("Response too large");
                }
                byte[] bytes=out.toByteArray();
                if(!image)return new String(bytes,UTF_8);
                if(bytes.length<3||bytes[0]!=-1||bytes[1]!=-40)throw new IOException("Invalid JPEG");
                write(photo(path.substring(12)),bytes);
                return "";
            }
        }finally{conn.disconnect();}
    }
    @Override protected void onActivityResult(int request,int result,Intent data){
        super.onActivityResult(request,result,data);
        if(result!=RESULT_OK)return;
        List<Uri> uris=new ArrayList<>();
        if(request==1)uris.add(camera);
        else if(data.getClipData()!=null){
            ClipData clips=data.getClipData();
            for(int i=0;i<clips.getItemCount();i++)uris.add(clips.getItemAt(i).getUri());
        }else uris.add(data.getData());
        for(Uri uri:uris)worker.execute(()->{
            try{
                Bitmap bitmap=ImageDecoder.decodeBitmap(ImageDecoder.createSource(getContentResolver(),uri),(decoder,info,source)->{
                    int w=info.getSize().getWidth(),h=info.getSize().getHeight();
                    double scale=Math.min(1,1800.0/Math.max(w,h));
                    decoder.setTargetSize(Math.max(1,(int)(w*scale)),Math.max(1,(int)(h*scale)));
                    decoder.setAllocator(ImageDecoder.ALLOCATOR_SOFTWARE);
                });
                ByteArrayOutputStream out=new ByteArrayOutputStream();
                bitmap.compress(Bitmap.CompressFormat.JPEG,88,out);bitmap.recycle();
                String id=UUID.randomUUID().toString().toUpperCase(Locale.ROOT);
                write(photo(id),out.toByteArray());
                js("picked('"+id+"')");
            }catch(Exception e){js("alert('Cannot read photo')");}
        });
    }
}
