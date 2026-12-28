const catalog=[
  [
    "name",
    "Name",
    "text",
    true,
    []
  ],
  [
    "year",
    "Year",
    "number",
    true,
    []
  ],
  [
    "season",
    "Season",
    "text",
    false,
    []
  ],
  [
    "itemNumber",
    "Item number",
    "number",
    true,
    []
  ],
  [
    "totalInSet",
    "Total in set",
    "number",
    true,
    []
  ],
  [
    "photo",
    "Photo",
    "photo",
    true,
    []
  ],
  [
    "description",
    "Description",
    "longText",
    true,
    []
  ],
  [
    "status",
    "Status",
    "dropdown",
    true,
    [
      "Owned",
      "Wanted"
    ]
  ],
  [
    "condition",
    "Condition",
    "dropdown",
    false,
    [
      "Mint",
      "Near Mint",
      "Good",
      "Fair",
      "Poor"
    ]
  ],
  [
    "edition",
    "Edition/Variant",
    "text",
    false,
    []
  ],
  [
    "publisher",
    "Publisher/Manufacturer",
    "text",
    false,
    []
  ],
  [
    "acquiredDate",
    "Acquired date",
    "date",
    false,
    []
  ],
  [
    "acquiredPrice",
    "Acquired price",
    "price",
    false,
    []
  ],
  [
    "estimatedValue",
    "Estimated value",
    "price",
    false,
    []
  ],
  [
    "quantity",
    "Quantity",
    "number",
    false,
    []
  ],
  [
    "barcode",
    "Barcode/Serial",
    "text",
    false,
    []
  ],
  [
    "tags",
    "Tags",
    "tags",
    false,
    []
  ],
  [
    "notes",
    "Notes",
    "longText",
    false,
    []
  ]
], translations={
  "": {},
  "“%@” will be removed from this collection.": {
    "de": "„%@“ wird aus dieser Sammlung entfernt.",
    "fr": "« %@ » sera retiré de cette collection.",
    "hy": "«%@»-ը կհեռացվի այս հավաքածուից։",
    "it": "«%@» sarà rimosso da questa raccolta.",
    "ru": "«%@» будет удалён из этой коллекции."
  },
  "“%@” will be removed from your home screen.": {
    "de": "„%@“ wird vom Home-Bildschirm entfernt.",
    "fr": "« %@ » sera retirée de l’écran d’accueil.",
    "hy": "«%@»-ը կհեռացվի հիմնական էկրանից։",
    "it": "«%@» sarà rimossa dalla schermata principale.",
    "ru": "«%@» будет убрана с главного экрана."
  },
  "“%@” will be removed. Values stored in it will be removed too.": {
    "de": "„%@“ wird entfernt. Die darin gespeicherten Werte werden ebenfalls entfernt.",
    "fr": "« %@ » sera supprimé. Les valeurs qui y sont enregistrées le seront aussi.",
    "hy": "«%@»-ը կհեռացվի։ Նրանում պահված արժեքները նույնպես կհեռացվեն։",
    "it": "«%@» sarà rimosso. Anche i valori salvati al suo interno saranno rimossi.",
    "ru": "«%@» будет удалено. Сохранённые в нём значения тоже удалятся."
  },
  "%@ must be a number.": {
    "de": "%@ muss eine Zahl sein.",
    "fr": "%@ doit être un nombre.",
    "hy": "«%@»-ը պետք է թիվ լինի։",
    "it": "%@ deve essere un numero.",
    "ru": "«%@» должно быть числом."
  },
  "%@, %@": {
    "en": "%1$@, %2$@"
  },
  "%lld options": {
    "de": "%lld Optionen",
    "fr": "%lld options",
    "hy": "%lld տարբերակ",
    "it": "%lld opzioni",
    "ru": "%lld вариантов"
  },
  "1 option": {
    "de": "1 Option",
    "fr": "1 option",
    "hy": "1 տարբերակ",
    "it": "1 opzione",
    "ru": "1 вариант"
  },
  "A photo could not be uploaded (%@). It will be tried again on the next sync.": {
    "de": "Ein Foto konnte nicht hochgeladen werden (%@). Beim nächsten Synchronisieren wird es erneut versucht.",
    "fr": "Une photo n’a pas pu être envoyée (%@). Elle sera réessayée à la prochaine synchronisation.",
    "hy": "Լուսանկարը չհաջողվեց վերբեռնել (%@)։ Հաջորդ համաժամեցման ժամանակ կփորձվի նորից։",
    "it": "Non è stato possibile caricare una foto (%@). Verrà riprovato alla prossima sincronizzazione.",
    "ru": "Не удалось отправить фото (%@). Попытка повторится при следующей синхронизации."
  },
  "A photo could not be uploaded. It will be tried again on the next sync.": {
    "de": "Ein Foto konnte nicht hochgeladen werden. Beim nächsten Synchronisieren wird es erneut versucht.",
    "fr": "Une photo n’a pas pu être envoyée. Elle sera réessayée à la prochaine synchronisation.",
    "hy": "Լուսանկարը չհաջողվեց վերբեռնել։ Հաջորդ համաժամեցման ժամանակ կփորձվի նորից։",
    "it": "Non è stato possibile caricare una foto. Verrà riprovato alla prossima sincronizzazione.",
    "ru": "Не удалось отправить фото. Попытка повторится при следующей синхронизации."
  },
  "A user key is saved on this device.": {
    "de": "Ein Benutzerschlüssel ist auf diesem Gerät gespeichert.",
    "fr": "Une clé utilisateur est enregistrée sur cet appareil.",
    "hy": "Օգտատիրոջ բանալին պահված է այս սարքում։",
    "it": "Una chiave utente è salvata su questo dispositivo.",
    "ru": "Ключ пользователя сохранён на этом устройстве."
  },
  "Acquired date": {
    "de": "Erwerbsdatum",
    "fr": "Date d’acquisition",
    "hy": "Ձեռքբերման ամսաթիվ",
    "it": "Data di acquisizione",
    "ru": "Дата приобретения"
  },
  "Acquired price": {
    "de": "Kaufpreis",
    "fr": "Prix d’achat",
    "hy": "Ձեռքբերման գին",
    "it": "Prezzo di acquisto",
    "ru": "Цена приобретения"
  },
  "Add": {
    "de": "Hinzufügen",
    "fr": "Ajouter",
    "hy": "Ավելացնել",
    "it": "Aggiungi",
    "ru": "Добавить"
  },
  "Add at least one dropdown option.": {
    "de": "Füge mindestens eine Auswahloption hinzu.",
    "fr": "Ajoutez au moins une option de liste.",
    "hy": "Ավելացրու առնվազն մեկ բացվող տարբերակ։",
    "it": "Aggiungi almeno un’opzione dell’elenco.",
    "ru": "Добавьте хотя бы один вариант списка."
  },
  "Add each choice a person can pick. Drag to reorder.": {
    "de": "Füge jede Auswahl hinzu. Ziehe, um die Reihenfolge zu ändern.",
    "fr": "Ajoutez chaque choix. Faites glisser pour réordonner.",
    "hy": "Ավելացրու յուրաքանչյուր ընտրություն։ Քաշիր՝ հերթականությունը փոխելու համար։",
    "it": "Aggiungi ogni scelta. Trascina per riordinare.",
    "ru": "Добавьте каждый вариант. Перетащите, чтобы изменить порядок."
  },
  "Add field": {
    "de": "Feld hinzufügen",
    "fr": "Ajouter un champ",
    "hy": "Ավելացնել դաշտ",
    "it": "Aggiungi campo",
    "ru": "Добавить поле"
  },
  "Add item": {
    "de": "Objekt hinzufügen",
    "fr": "Ajouter un objet",
    "hy": "Ավելացնել առարկա",
    "it": "Aggiungi oggetto",
    "ru": "Добавить предмет"
  },
  "Add option": {
    "de": "Option hinzufügen",
    "fr": "Ajouter une option",
    "hy": "Ավելացնել տարբերակ",
    "it": "Aggiungi opzione",
    "ru": "Добавить вариант"
  },
  "Add the first item in %@.": {
    "de": "Füge das erste Objekt in %@ hinzu.",
    "fr": "Ajoutez le premier objet dans %@.",
    "hy": "Ավելացրու առաջին առարկան «%@»-ում։",
    "it": "Aggiungi il primo oggetto in %@.",
    "ru": "Добавьте первый предмет в «%@»."
  },
  "Adding photo": {
    "de": "Foto wird hinzugefügt",
    "fr": "Ajout de la photo",
    "hy": "Լուսանկարը ավելացվում է",
    "it": "Aggiunta foto",
    "ru": "Добавление фото"
  },
  "All": {
    "de": "Alle",
    "fr": "Tous",
    "hy": "Բոլորը",
    "it": "Tutti",
    "ru": "Все"
  },
  "Always on": {
    "de": "Immer an",
    "fr": "Toujours activé",
    "hy": "Միշտ միացված",
    "it": "Sempre attivo",
    "ru": "Всегда включено"
  },
  "Applies to every item in this collection.": {
    "de": "Gilt für jedes Objekt in dieser Sammlung.",
    "fr": "S’applique à chaque objet de cette collection.",
    "hy": "Գործում է այս հավաքածուի յուրաքանչյուր առարկայի համար։",
    "it": "Vale per ogni oggetto di questa raccolta.",
    "ru": "Применяется к каждому предмету этой коллекции."
  },
  "Barcode/Serial": {
    "de": "Strichcode/Seriennummer",
    "fr": "Code-barres/numéro de série",
    "hy": "Գծակոդ/սերիական համար",
    "it": "Codice a barre/seriale",
    "ru": "Штрихкод/серийный номер"
  },
  "Built-in fields can be turned off, not deleted.": {
    "de": "Eingebaute Felder können ausgeschaltet, aber nicht gelöscht werden.",
    "fr": "Les champs intégrés peuvent être désactivés, pas supprimés.",
    "hy": "Ներկառուցված դաշտերը կարելի է անջատել, բայց ոչ ջնջել։",
    "it": "I campi integrati si possono disattivare, non eliminare.",
    "ru": "Встроенные поля можно выключить, но не удалить."
  },
  "Built-in fields cannot be renamed.": {
    "de": "Eingebaute Felder können nicht umbenannt werden.",
    "fr": "Les champs intégrés ne peuvent pas être renommés.",
    "hy": "Ներկառուցված դաշտերը հնարավոր չէ վերանվանել։",
    "it": "I campi integrati non si possono rinominare.",
    "ru": "Встроенные поля нельзя переименовать."
  },
  "by RRZQ": {
    "de": "by RRZQ",
    "fr": "by RRZQ",
    "hy": "by RRZQ",
    "it": "by RRZQ",
    "ru": "by RRZQ"
  },
  "Camera": {
    "de": "Kamera",
    "fr": "Appareil photo",
    "hy": "Տեսախցիկ",
    "it": "Fotocamera",
    "ru": "Камера"
  },
  "Camera access is off. You can turn it on in Settings.": {
    "de": "Der Kamerazugriff ist aus. Du kannst ihn in den Einstellungen einschalten.",
    "fr": "L’accès à l’appareil photo est désactivé. Vous pouvez l’activer dans Réglages.",
    "hy": "Տեսախցիկի հասանելիությունն անջատված է։ Կարող ես միացնել Կարգավորումներում։",
    "it": "L’accesso alla fotocamera è disattivato. Puoi attivarlo in Impostazioni.",
    "ru": "Доступ к камере выключен. Его можно включить в Настройках."
  },
  "Cancel": {
    "de": "Abbrechen",
    "fr": "Annuler",
    "hy": "Չեղարկել",
    "it": "Annulla",
    "ru": "Отмена"
  },
  "Change icon": {
    "de": "Symbol ändern",
    "fr": "Changer l’icône",
    "hy": "Փոխել պատկերակը",
    "it": "Cambia icona",
    "ru": "Изменить значок"
  },
  "Checking iCloud…": {
    "de": "iCloud wird geprüft…",
    "fr": "Vérification d’iCloud…",
    "hy": "iCloud-ը ստուգվում է…",
    "it": "Controllo di iCloud…",
    "ru": "Проверка iCloud…"
  },
  "Choose a text, number, date, yes/no, dropdown, or price field.": {
    "de": "Wähle ein Feld für Text, Zahl, Datum, Ja/Nein, Auswahl oder Preis.",
    "fr": "Choisissez un champ texte, nombre, date, oui/non, liste ou prix.",
    "hy": "Ընտրիր տեքստ, թիվ, ամսաթիվ, այո/ոչ, ցանկ կամ գին։",
    "it": "Scegli un campo testo, numero, data, sì/no, elenco o prezzo.",
    "ru": "Выберите поле: текст, число, дата, да/нет, список или цена."
  },
  "Close": {
    "de": "Schließen",
    "fr": "Fermer",
    "hy": "Փակել",
    "it": "Chiudi",
    "ru": "Закрыть"
  },
  "Collection removed": {
    "de": "Sammlung entfernt",
    "fr": "Collection retirée",
    "hy": "Հավաքածուն հեռացված է",
    "it": "Raccolta rimossa",
    "ru": "Коллекция удалена"
  },
  "Collector": {
    "de": "Collector",
    "fr": "Collector",
    "hy": "Collector",
    "it": "Collector",
    "ru": "Collector"
  },
  "Collector could not open the data stored on this device.": {
    "de": "Collector konnte die auf diesem Gerät gespeicherten Daten nicht öffnen.",
    "fr": "Collector n’a pas pu ouvrir les données enregistrées sur cet appareil.",
    "hy": "Collector-ը չկարողացավ բացել այս սարքում պահված տվյալները։",
    "it": "Collector non è riuscito ad aprire i dati salvati su questo dispositivo.",
    "ru": "Collector не смог открыть данные, сохранённые на этом устройстве."
  },
  "Condition": {
    "de": "Zustand",
    "fr": "État",
    "hy": "Վիճակ",
    "it": "Condizione",
    "ru": "Состояние"
  },
  "Connection failed. %@": {
    "de": "Verbindung fehlgeschlagen. %@",
    "fr": "Échec de la connexion. %@",
    "hy": "Կապը չհաջողվեց։ %@",
    "it": "Connessione non riuscita. %@",
    "ru": "Не удалось подключиться. %@"
  },
  "Connection failed. Could not reach the server.": {
    "de": "Verbindung fehlgeschlagen. Der Server war nicht erreichbar.",
    "fr": "Échec de la connexion. Le serveur est injoignable.",
    "hy": "Կապը չհաջողվեց։ Սերվերը հասանելի չէ։",
    "it": "Connessione non riuscita. Impossibile raggiungere il server.",
    "ru": "Не удалось подключиться. Сервер недоступен."
  },
  "Connection succeeded.": {
    "de": "Verbindung hergestellt.",
    "fr": "Connexion établie.",
    "hy": "Կապը հաստատվեց։",
    "it": "Connessione riuscita.",
    "ru": "Соединение установлено."
  },
  "Could not open your library": {
    "de": "Deine Bibliothek konnte nicht geöffnet werden",
    "fr": "Impossible d’ouvrir votre bibliothèque",
    "hy": "Չհաջողվեց բացել գրադարանը",
    "it": "Impossibile aprire la libreria",
    "ru": "Не удалось открыть библиотеку"
  },
  "Could not reach the server.": {
    "de": "Der Server war nicht erreichbar.",
    "fr": "Impossible de joindre le serveur.",
    "hy": "Սերվերը հասանելի չէր։",
    "it": "Impossibile raggiungere il server.",
    "ru": "Не удалось связаться с сервером."
  },
  "Could not read response (HTTP %lld). %@": {
    "de": "Die Antwort konnte nicht gelesen werden (HTTP %lld). %@",
    "fr": "Impossible de lire la réponse (HTTP %lld). %@",
    "hy": "Պատասխանը չհաջողվեց կարդալ (HTTP %lld)։ %@",
    "it": "Impossibile leggere la risposta (HTTP %lld). %@",
    "ru": "Не удалось прочитать ответ (HTTP %lld). %@"
  },
  "Could not read response. %@": {
    "de": "Die Antwort konnte nicht gelesen werden. %@",
    "fr": "Impossible de lire la réponse. %@",
    "hy": "Պատասխանը չհաջողվեց կարդալ։ %@",
    "it": "Impossibile leggere la risposta. %@",
    "ru": "Не удалось прочитать ответ. %@"
  },
  "Could not save": {
    "de": "Konnte nicht sichern",
    "fr": "Enregistrement impossible",
    "hy": "Չհաջողվեց պահպանել",
    "it": "Impossibile salvare",
    "ru": "Не удалось сохранить"
  },
  "Could not update fields": {
    "de": "Felder konnten nicht aktualisiert werden",
    "fr": "Impossible de mettre à jour les champs",
    "hy": "Դաշտերը չհաջողվեց թարմացնել",
    "it": "Impossibile aggiornare i campi",
    "ru": "Не удалось обновить поля"
  },
  "Custom": {
    "de": "Eigenes",
    "fr": "Personnalisé",
    "hy": "Սեփական",
    "it": "Personalizzato",
    "ru": "Своё"
  },
  "Date": {
    "de": "Datum",
    "fr": "Date",
    "hy": "Ամսաթիվ",
    "it": "Data",
    "ru": "Дата"
  },
  "Default icon": {},
  "Delete": {
    "de": "Löschen",
    "fr": "Supprimer",
    "hy": "Ջնջել",
    "it": "Elimina",
    "ru": "Удалить"
  },
  "Delete item": {
    "de": "Objekt löschen",
    "fr": "Supprimer l’objet",
    "hy": "Ջնջել առարկան",
    "it": "Elimina oggetto",
    "ru": "Удалить предмет"
  },
  "Delete this collection?": {
    "de": "Diese Sammlung löschen?",
    "fr": "Supprimer cette collection ?",
    "hy": "Ջնջե՞լ այս հավաքածուն",
    "it": "Eliminare questa raccolta?",
    "ru": "Удалить эту коллекцию?"
  },
  "Delete this field?": {
    "de": "Dieses Feld löschen?",
    "fr": "Supprimer ce champ ?",
    "hy": "Ջնջե՞լ այս դաշտը",
    "it": "Eliminare questo campo?",
    "ru": "Удалить это поле?"
  },
  "Delete this item?": {
    "de": "Dieses Objekt löschen?",
    "fr": "Supprimer cet objet ?",
    "hy": "Ջնջե՞լ այս առարկան",
    "it": "Eliminare questo oggetto?",
    "ru": "Удалить этот предмет?"
  },
  "Description": {
    "de": "Beschreibung",
    "fr": "Description",
    "hy": "Նկարագրություն",
    "it": "Descrizione",
    "ru": "Описание"
  },
  "Details": {
    "de": "Angaben",
    "fr": "Détails",
    "hy": "Մանրամասներ",
    "it": "Dettagli",
    "ru": "Сведения"
  },
  "Done": {
    "de": "Fertig",
    "fr": "OK",
    "hy": "Պատրաստ է",
    "it": "Fine",
    "ru": "Готово"
  },
  "Drag to reorder. The first photo is the main photo.": {
    "de": "Ziehe, um die Reihenfolge zu ändern. Das erste Foto ist das Hauptfoto.",
    "fr": "Faites glisser pour réordonner. La première photo est la photo principale.",
    "hy": "Քաշիր՝ հերթականությունը փոխելու համար։ Առաջին լուսանկարը գլխավորն է։",
    "it": "Trascina per riordinare. La prima foto è la foto principale.",
    "ru": "Перетащите, чтобы изменить порядок. Первое фото — основное."
  },
  "Dropdown": {
    "de": "Auswahlliste",
    "fr": "Liste",
    "hy": "Բացվող ցանկ",
    "it": "Elenco",
    "ru": "Список"
  },
  "Edit": {
    "de": "Bearbeiten",
    "fr": "Modifier",
    "hy": "Խմբագրել",
    "it": "Modifica",
    "ru": "Изменить"
  },
  "Edit field": {
    "de": "Feld bearbeiten",
    "fr": "Modifier le champ",
    "hy": "Խմբագրել դաշտը",
    "it": "Modifica campo",
    "ru": "Изменить поле"
  },
  "Edit item": {
    "de": "Objekt bearbeiten",
    "fr": "Modifier l’objet",
    "hy": "Խմբագրել առարկան",
    "it": "Modifica oggetto",
    "ru": "Изменить предмет"
  },
  "Edition/Variant": {
    "de": "Ausgabe/Variante",
    "fr": "Édition/variante",
    "hy": "Հրատարակություն/տարբերակ",
    "it": "Edizione/variante",
    "ru": "Издание/вариант"
  },
  "Enter a label.": {
    "de": "Gib eine Bezeichnung ein.",
    "fr": "Saisissez un libellé.",
    "hy": "Մուտքագրիր անվանում։",
    "it": "Inserisci un’etichetta.",
    "ru": "Введите название."
  },
  "Enter a name.": {
    "de": "Gib einen Namen ein.",
    "fr": "Saisissez un nom.",
    "hy": "Մուտքագրիր անուն։",
    "it": "Inserisci un nome.",
    "ru": "Введите название."
  },
  "Enter a server URL, such as https://example.com.": {
    "de": "Gib eine Server-URL ein, zum Beispiel https://example.com.",
    "fr": "Saisissez une URL de serveur, par exemple https://example.com.",
    "hy": "Մուտքագրիր սերվերի հասցե, օրինակ https://example.com։",
    "it": "Inserisci un URL del server, ad esempio https://example.com.",
    "ru": "Введите адрес сервера, например https://example.com."
  },
  "Enter a user key before syncing.": {
    "de": "Gib vor dem Synchronisieren einen Benutzerschlüssel ein.",
    "fr": "Saisissez une clé utilisateur avant de synchroniser.",
    "hy": "Համաժամեցնելուց առաջ մուտքագրիր օգտատիրոջ բանալի։",
    "it": "Inserisci una chiave utente prima di sincronizzare.",
    "ru": "Введите ключ пользователя перед синхронизацией."
  },
  "Estimated value": {
    "de": "Geschätzter Wert",
    "fr": "Valeur estimée",
    "hy": "Գնահատված արժեք",
    "it": "Valore stimato",
    "ru": "Оценочная стоимость"
  },
  "Fair": {
    "de": "Ausreichend",
    "fr": "Moyen",
    "hy": "Բավարար",
    "it": "Discreto",
    "ru": "Удовлетворительное"
  },
  "Fields": {
    "de": "Felder",
    "fr": "Champs",
    "hy": "Դաշտեր",
    "it": "Campi",
    "ru": "Поля"
  },
  "for setup sync, check:": {
    "de": "Zur Einrichtung der Synchronisierung:",
    "fr": "Pour configurer la synchronisation :",
    "hy": "Համաժամեցումը կարգավորելու համար՝",
    "it": "Per configurare la sincronizzazione:",
    "ru": "Для настройки синхронизации:"
  },
  "Good": {
    "de": "Gut",
    "fr": "Bon",
    "hy": "Լավ",
    "it": "Buono",
    "ru": "Хорошее"
  },
  "iCloud": {
    "de": "iCloud",
    "fr": "iCloud",
    "hy": "iCloud",
    "it": "iCloud",
    "ru": "iCloud"
  },
  "iCloud data for Collector was removed. This device kept its library and will upload it again.": {
    "de": "Die iCloud-Daten von Collector wurden entfernt. Dieses Gerät hat seine Bibliothek behalten und lädt sie erneut hoch.",
    "fr": "Les données iCloud de Collector ont été supprimées. Cet appareil a conservé sa bibliothèque et la renverra.",
    "hy": "Collector-ի iCloud տվյալները հեռացվել են։ Այս սարքը պահեց իր գրադարանը և նորից կվերբեռնի այն։",
    "it": "I dati iCloud di Collector sono stati rimossi. Questo dispositivo ha conservato la libreria e la caricherà di nuovo.",
    "ru": "Данные Collector в iCloud удалены. Это устройство сохранило библиотеку и загрузит её снова."
  },
  "iCloud is not available right now.": {
    "de": "iCloud ist gerade nicht verfügbar.",
    "fr": "iCloud n’est pas disponible pour le moment.",
    "hy": "iCloud-ը հիմա հասանելի չէ։",
    "it": "iCloud non è disponibile in questo momento.",
    "ru": "iCloud сейчас недоступен."
  },
  "iCloud is restricted on this device.": {
    "de": "iCloud ist auf diesem Gerät eingeschränkt.",
    "fr": "iCloud est restreint sur cet appareil.",
    "hy": "iCloud-ը այս սարքում սահմանափակված է։",
    "it": "iCloud è limitato su questo dispositivo.",
    "ru": "iCloud ограничен на этом устройстве."
  },
  "iCloud is temporarily unavailable.": {
    "de": "iCloud ist vorübergehend nicht verfügbar.",
    "fr": "iCloud est temporairement indisponible.",
    "hy": "iCloud-ը ժամանակավորապես հասանելի չէ։",
    "it": "iCloud è temporaneamente non disponibile.",
    "ru": "iCloud временно недоступен."
  },
  "iCloud sync is restricted on this device.": {
    "de": "Die iCloud-Synchronisierung ist auf diesem Gerät eingeschränkt.",
    "fr": "La synchronisation iCloud est restreinte sur cet appareil.",
    "hy": "iCloud համաժամեցումն այս սարքում սահմանափակված է։",
    "it": "La sincronizzazione iCloud è limitata su questo dispositivo.",
    "ru": "Синхронизация iCloud ограничена на этом устройстве."
  },
  "Icon": {
    "de": "Symbol",
    "fr": "Icône",
    "hy": "Պատկերակ",
    "it": "Icona",
    "ru": "Значок"
  },
  "It was removed from this device.": {
    "de": "Es wurde von diesem Gerät entfernt.",
    "fr": "Il a été retiré de cet appareil.",
    "hy": "Այն հեռացվել է այս սարքից։",
    "it": "È stato rimosso da questo dispositivo.",
    "ru": "Он был удалён с этого устройства."
  },
  "Item number": {
    "de": "Objektnummer",
    "fr": "Numéro d’objet",
    "hy": "Առարկայի համար",
    "it": "Numero oggetto",
    "ru": "Номер предмета"
  },
  "Item removed": {
    "de": "Objekt entfernt",
    "fr": "Objet retiré",
    "hy": "Առարկան հեռացված է",
    "it": "Oggetto rimosso",
    "ru": "Предмет удалён"
  },
  "Label": {
    "de": "Bezeichnung",
    "fr": "Libellé",
    "hy": "Անվանում",
    "it": "Etichetta",
    "ru": "Название"
  },
  "Last sync": {
    "de": "Letzte Synchronisierung",
    "fr": "Dernière synchronisation",
    "hy": "Վերջին համաժամեցում",
    "it": "Ultima sincronizzazione",
    "ru": "Последняя синхронизация"
  },
  "Loading fields": {},
  "Loading item": {
    "de": "Objekt wird geladen",
    "fr": "Chargement de l’objet",
    "hy": "Առարկան բեռնվում է",
    "it": "Caricamento oggetto",
    "ru": "Загрузка предмета"
  },
  "Loading items": {
    "de": "Objekte werden geladen",
    "fr": "Chargement des objets",
    "hy": "Առարկաները բեռնվում են",
    "it": "Caricamento oggetti",
    "ru": "Загрузка предметов"
  },
  "Long text": {
    "de": "Langer Text",
    "fr": "Texte long",
    "hy": "Երկար տեքստ",
    "it": "Testo lungo",
    "ru": "Длинный текст"
  },
  "Main photo": {
    "de": "Hauptfoto",
    "fr": "Photo principale",
    "hy": "Գլխավոր լուսանկար",
    "it": "Foto principale",
    "ru": "Основное фото"
  },
  "Main photo actions": {},
  "Make main photo": {
    "de": "Als Hauptfoto festlegen",
    "fr": "Définir comme photo principale",
    "hy": "Դարձնել գլխավոր",
    "it": "Imposta come foto principale",
    "ru": "Сделать основным"
  },
  "Mint": {
    "de": "Makellos",
    "fr": "Neuf",
    "hy": "Կատարյալ",
    "it": "Perfetto",
    "ru": "Идеальное"
  },
  "Move down": {
    "de": "Nach unten",
    "fr": "Descendre",
    "hy": "Ներքև",
    "it": "Sposta giù",
    "ru": "Ниже"
  },
  "Move up": {
    "de": "Nach oben",
    "fr": "Monter",
    "hy": "Վերև",
    "it": "Sposta su",
    "ru": "Выше"
  },
  "Name": {
    "de": "Name",
    "fr": "Nom",
    "hy": "Անուն",
    "it": "Nome",
    "ru": "Название"
  },
  "Name is always on": {
    "de": "Name ist immer an",
    "fr": "Le nom est toujours activé",
    "hy": "Անունը միշտ միացված է",
    "it": "Il nome è sempre attivo",
    "ru": "Название всегда включено"
  },
  "Name stays on so every item can be identified.": {
    "de": "Name bleibt an, damit jedes Objekt erkennbar bleibt.",
    "fr": "Le nom reste activé pour que chaque objet puisse être identifié.",
    "hy": "Անունը մնում է միացված, որպեսզի յուրաքանչյուր առարկա ճանաչելի լինի։",
    "it": "Il nome resta attivo così ogni oggetto si può riconoscere.",
    "ru": "Название остаётся включённым, чтобы каждый предмет можно было узнать."
  },
  "Near Mint": {
    "de": "Fast makellos",
    "fr": "Quasi neuf",
    "hy": "Գրեթե կատարյալ",
    "it": "Quasi perfetto",
    "ru": "Почти идеальное"
  },
  "Never": {
    "de": "Nie",
    "fr": "Jamais",
    "hy": "Երբեք",
    "it": "Mai",
    "ru": "Никогда"
  },
  "New collection": {
    "de": "Neue Sammlung",
    "fr": "Nouvelle collection",
    "hy": "Նոր հավաքածու",
    "it": "Nuova raccolta",
    "ru": "Новая коллекция"
  },
  "New item": {
    "de": "Neues Objekt",
    "fr": "Nouvel objet",
    "hy": "Նոր առարկա",
    "it": "Nuovo oggetto",
    "ru": "Новый предмет"
  },
  "No": {
    "de": "Nein",
    "fr": "Non",
    "hy": "Ոչ",
    "it": "No",
    "ru": "Нет"
  },
  "No collections yet": {
    "de": "Noch keine Sammlungen",
    "fr": "Aucune collection pour le moment",
    "hy": "Դեռ հավաքածուներ չկան",
    "it": "Nessuna raccolta",
    "ru": "Пока нет коллекций"
  },
  "No fields": {
    "de": "Keine Felder",
    "fr": "Aucun champ",
    "hy": "Դաշտեր չկան",
    "it": "Nessun campo",
    "ru": "Нет полей"
  },
  "No items with this status": {
    "de": "Keine Objekte mit diesem Status",
    "fr": "Aucun objet avec ce statut",
    "hy": "Այս կարգավիճակով առարկաներ չկան",
    "it": "Nessun oggetto con questo stato",
    "ru": "Нет предметов с этим статусом"
  },
  "No items yet": {
    "de": "Noch keine Objekte",
    "fr": "Aucun objet pour le moment",
    "hy": "Դեռ առարկաներ չկան",
    "it": "Nessun oggetto",
    "ru": "Пока нет предметов"
  },
  "No other details yet.": {
    "de": "Noch keine weiteren Angaben.",
    "fr": "Aucun autre détail pour le moment.",
    "hy": "Այլ մանրամասներ դեռ չկան։",
    "it": "Nessun altro dettaglio.",
    "ru": "Других сведений пока нет."
  },
  "No response.": {
    "de": "Keine Antwort.",
    "fr": "Aucune réponse.",
    "hy": "Պատասխան չկա։",
    "it": "Nessuna risposta.",
    "ru": "Нет ответа."
  },
  "Not set": {
    "de": "Nicht festgelegt",
    "fr": "Non défini",
    "hy": "Նշված չէ",
    "it": "Non impostato",
    "ru": "Не задано"
  },
  "Not signed in to iCloud.": {
    "de": "Nicht bei iCloud angemeldet.",
    "fr": "Non connecté à iCloud.",
    "hy": "iCloud մուտք չկա։",
    "it": "Accesso a iCloud non eseguito.",
    "ru": "Нет входа в iCloud."
  },
  "Not synced yet.": {
    "de": "Noch nicht synchronisiert.",
    "fr": "Pas encore synchronisé.",
    "hy": "Դեռ համաժամեցված չէ։",
    "it": "Non ancora sincronizzato.",
    "ru": "Ещё не синхронизировано."
  },
  "Notes": {
    "de": "Notizen",
    "fr": "Notes",
    "hy": "Նշումներ",
    "it": "Note",
    "ru": "Заметки"
  },
  "Number": {
    "de": "Zahl",
    "fr": "Nombre",
    "hy": "Թիվ",
    "it": "Numero",
    "ru": "Число"
  },
  "Offline. Your collections stay on this device.": {
    "de": "Offline. Deine Sammlungen bleiben auf diesem Gerät.",
    "fr": "Hors ligne. Vos collections restent sur cet appareil.",
    "hy": "Անցանց ես։ Հավաքածուները մնում են այս սարքում։",
    "it": "Non in linea. Le raccolte restano su questo dispositivo.",
    "ru": "Нет сети. Коллекции остаются на этом устройстве."
  },
  "OK": {
    "de": "OK",
    "fr": "OK",
    "hy": "Լավ",
    "it": "OK",
    "ru": "ОК"
  },
  "One of the photos could not be used. Choose a different photo.": {
    "de": "Eines der Fotos konnte nicht verwendet werden. Wähle ein anderes Foto.",
    "fr": "L’une des photos n’a pas pu être utilisée. Choisissez-en une autre.",
    "hy": "Լուսանկարներից մեկը չհաջողվեց օգտագործել։ Ընտրիր մեկ ուրիշը։",
    "it": "Una delle foto non può essere usata. Scegline un’altra.",
    "ru": "Одно из фото не удалось использовать. Выберите другое."
  },
  "Open Settings": {
    "de": "Einstellungen öffnen",
    "fr": "Ouvrir Réglages",
    "hy": "Բացել Կարգավորումները",
    "it": "Apri Impostazioni",
    "ru": "Открыть «Настройки»"
  },
  "Opens the collection": {},
  "Opens the photo full screen": {
    "de": "Öffnet das Foto im Vollbild",
    "fr": "Ouvre la photo en plein écran",
    "hy": "Բացում է լուսանկարը ամբողջ էկրանով",
    "it": "Apre la foto a schermo intero",
    "ru": "Открывает фото на весь экран"
  },
  "Option": {
    "de": "Option",
    "fr": "Option",
    "hy": "Տարբերակ",
    "it": "Opzione",
    "ru": "Вариант"
  },
  "Options": {
    "de": "Optionen",
    "fr": "Options",
    "hy": "Տարբերակներ",
    "it": "Opzioni",
    "ru": "Варианты"
  },
  "Owned": {
    "de": "Vorhanden",
    "fr": "Possédé",
    "hy": "Կա",
    "it": "Posseduto",
    "ru": "Есть"
  },
  "Photo": {
    "de": "Foto",
    "fr": "Photo",
    "hy": "Լուսանկար",
    "it": "Foto",
    "ru": "Фото"
  },
  "Photo %lld of %lld": {
    "de": "Foto %1$lld von %2$lld",
    "fr": "Photo %1$lld sur %2$lld",
    "hy": "Լուսանկար %1$lld / %2$lld",
    "it": "Foto %1$lld di %2$lld",
    "ru": "Фото %1$lld из %2$lld"
  },
  "Photo actions": {},
  "Photo library": {
    "de": "Fotomediathek",
    "fr": "Photothèque",
    "hy": "Լուսանկարների գրադարան",
    "it": "Libreria foto",
    "ru": "Медиатека"
  },
  "Photos": {
    "de": "Fotos",
    "fr": "Photos",
    "hy": "Լուսանկարներ",
    "it": "Foto",
    "ru": "Фото"
  },
  "Poor": {
    "de": "Schlecht",
    "fr": "Mauvais",
    "hy": "Վատ",
    "it": "Scarso",
    "ru": "Плохое"
  },
  "Price": {
    "de": "Preis",
    "fr": "Prix",
    "hy": "Գին",
    "it": "Prezzo",
    "ru": "Цена"
  },
  "Publisher/Manufacturer": {
    "de": "Verlag/Hersteller",
    "fr": "Éditeur/fabricant",
    "hy": "Հրատարակիչ/արտադրող",
    "it": "Editore/produttore",
    "ru": "Издатель/производитель"
  },
  "Quantity": {
    "de": "Anzahl",
    "fr": "Quantité",
    "hy": "Քանակ",
    "it": "Quantità",
    "ru": "Количество"
  },
  "Recently added": {
    "de": "Zuletzt hinzugefügt",
    "fr": "Ajoutés récemment",
    "hy": "Վերջերս ավելացված",
    "it": "Aggiunti di recente",
    "ru": "Недавно добавленные"
  },
  "Remove icon": {
    "de": "Symbol entfernen",
    "fr": "Supprimer l’icône",
    "hy": "Հեռացնել պատկերակը",
    "it": "Rimuovi icona",
    "ru": "Удалить значок"
  },
  "Remove saved key": {
    "de": "Gespeicherten Schlüssel entfernen",
    "fr": "Supprimer la clé enregistrée",
    "hy": "Հեռացնել պահված բանալին",
    "it": "Rimuovi la chiave salvata",
    "ru": "Удалить сохранённый ключ"
  },
  "Rename": {
    "de": "Umbenennen",
    "fr": "Renommer",
    "hy": "Վերանվանել",
    "it": "Rinomina",
    "ru": "Переименовать"
  },
  "REST API": {
    "de": "REST-API",
    "fr": "API REST",
    "hy": "REST API",
    "it": "API REST",
    "ru": "REST API"
  },
  "Save": {
    "de": "Sichern",
    "fr": "Enregistrer",
    "hy": "Պահպանել",
    "it": "Salva",
    "ru": "Сохранить"
  },
  "Search items": {
    "de": "Objekte suchen",
    "fr": "Rechercher des objets",
    "hy": "Որոնել առարկաներ",
    "it": "Cerca oggetti",
    "ru": "Поиск предметов"
  },
  "Season": {
    "de": "Staffel",
    "fr": "Saison",
    "hy": "Եթերաշրջան",
    "it": "Stagione",
    "ru": "Сезон"
  },
  "Selected icon": {},
  "Server": {
    "de": "Server",
    "fr": "Serveur",
    "hy": "Սերվեր",
    "it": "Server",
    "ru": "Сервер"
  },
  "Server URL": {
    "de": "Server-URL",
    "fr": "URL du serveur",
    "hy": "Սերվերի հասցե",
    "it": "URL del server",
    "ru": "Адрес сервера"
  },
  "Settings": {
    "de": "Einstellungen",
    "fr": "Réglages",
    "hy": "Կարգավորումներ",
    "it": "Impostazioni",
    "ru": "Настройки"
  },
  "Show": {
    "de": "Zeigen",
    "fr": "Afficher",
    "hy": "Ցույց տալ",
    "it": "Mostra",
    "ru": "Показать"
  },
  "Show as grid": {
    "de": "Als Raster zeigen",
    "fr": "Afficher en grille",
    "hy": "Ցույց տալ որպես ցանց",
    "it": "Mostra come griglia",
    "ru": "Показать сеткой"
  },
  "Show as list": {
    "de": "Als Liste zeigen",
    "fr": "Afficher en liste",
    "hy": "Ցույց տալ որպես ցանկ",
    "it": "Mostra come elenco",
    "ru": "Показать списком"
  },
  "Shows item details": {
    "de": "Zeigt die Objektdetails",
    "fr": "Affiche les détails de l’objet",
    "hy": "Ցույց է տալիս առարկայի մանրամասները",
    "it": "Mostra i dettagli dell’oggetto",
    "ru": "Показывает сведения о предмете"
  },
  "Shows or hides this field": {
    "de": "Blendet dieses Feld ein oder aus",
    "fr": "Affiche ou masque ce champ",
    "hy": "Ցույց է տալիս կամ թաքցնում այս դաշտը",
    "it": "Mostra o nasconde questo campo",
    "ru": "Показывает или скрывает это поле"
  },
  "Sign in to iCloud in the Settings app, then try again.": {
    "de": "Melde dich in der App „Einstellungen“ bei iCloud an und versuche es erneut.",
    "fr": "Connectez-vous à iCloud dans Réglages, puis réessayez.",
    "hy": "Մուտք գործիր iCloud Կարգավորումներ հավելվածում, ապա կրկին փորձիր։",
    "it": "Accedi a iCloud nell’app Impostazioni, poi riprova.",
    "ru": "Войдите в iCloud в приложении «Настройки» и повторите попытку."
  },
  "Sign in to iCloud in the Settings app, then try again. Collections on this device were kept.": {
    "de": "Melde dich in der App „Einstellungen“ bei iCloud an und versuche es erneut. Die Sammlungen auf diesem Gerät wurden behalten.",
    "fr": "Connectez-vous à iCloud dans Réglages, puis réessayez. Les collections de cet appareil ont été conservées.",
    "hy": "Մուտք գործիր iCloud Կարգավորումներում, ապա կրկին փորձիր։ Այս սարքի հավաքածուները պահպանվել են։",
    "it": "Accedi a iCloud in Impostazioni, poi riprova. Le raccolte su questo dispositivo sono state conservate.",
    "ru": "Войдите в iCloud в «Настройках» и повторите попытку. Коллекции на этом устройстве сохранены."
  },
  "Signed in to iCloud": {
    "de": "Bei iCloud angemeldet",
    "fr": "Connecté à iCloud",
    "hy": "Մուտք ես գործել iCloud",
    "it": "Accesso a iCloud eseguito",
    "ru": "Вход в iCloud выполнен"
  },
  "Something went wrong": {
    "de": "Etwas ist schiefgelaufen",
    "fr": "Une erreur s’est produite",
    "hy": "Ինչ-որ բան սխալ գնաց",
    "it": "Qualcosa è andato storto",
    "ru": "Что-то пошло не так"
  },
  "Sort": {
    "de": "Sortieren",
    "fr": "Trier",
    "hy": "Դասավորել",
    "it": "Ordina",
    "ru": "Сортировка"
  },
  "Start a collection for cards, comics, coins, or anything you keep.": {
    "de": "Lege eine Sammlung für Karten, Comics, Münzen oder alles an, was du behältst.",
    "fr": "Commencez une collection de cartes, de bandes dessinées, de pièces ou de tout ce que vous gardez.",
    "hy": "Սկսիր հավաքածու քարտերի, կոմիքսների, մետաղադրամների կամ այն ամենի համար, ինչ պահում ես։",
    "it": "Inizia una raccolta di carte, fumetti, monete o di qualsiasi cosa tu conservi.",
    "ru": "Создайте коллекцию для карточек, комиксов, монет или чего угодно."
  },
  "Status": {
    "de": "Status",
    "fr": "Statut",
    "hy": "Կարգավիճակ",
    "it": "Stato",
    "ru": "Статус"
  },
  "Switches between a photo grid and a list": {
    "de": "Wechselt zwischen Fotoraster und Liste",
    "fr": "Passe de la grille photo à la liste",
    "hy": "Փոխում է լուսանկարների ցանցը և ցանկը",
    "it": "Passa dalla griglia foto all’elenco",
    "ru": "Переключает фотосетку и список"
  },
  "Sync": {
    "de": "Synchronisieren",
    "fr": "Synchroniser",
    "hy": "Համաժամեցում",
    "it": "Sincronizza",
    "ru": "Синхронизация"
  },
  "Sync did not finish. Your collections stay on this device.": {
    "de": "Die Synchronisierung wurde nicht abgeschlossen. Deine Sammlungen bleiben auf diesem Gerät.",
    "fr": "La synchronisation ne s’est pas terminée. Vos collections restent sur cet appareil.",
    "hy": "Համաժամեցումը չավարտվեց։ Հավաքածուները մնում են այս սարքում։",
    "it": "La sincronizzazione non è terminata. Le raccolte restano su questo dispositivo.",
    "ru": "Синхронизация не завершилась. Коллекции остаются на этом устройстве."
  },
  "Sync is off.": {
    "de": "Synchronisierung ist aus.",
    "fr": "La synchronisation est désactivée.",
    "hy": "Համաժամեցումն անջատված է։",
    "it": "La sincronizzazione è disattivata.",
    "ru": "Синхронизация выключена."
  },
  "Sync is on.": {
    "de": "Synchronisierung ist an.",
    "fr": "La synchronisation est activée.",
    "hy": "Համաժամեցումը միացված է։",
    "it": "La sincronizzazione è attiva.",
    "ru": "Синхронизация включена."
  },
  "Sync now": {
    "de": "Jetzt synchronisieren",
    "fr": "Synchroniser maintenant",
    "hy": "Համաժամեցնել հիմա",
    "it": "Sincronizza ora",
    "ru": "Синхронизировать сейчас"
  },
  "Sync stays off until you turn it on. Your collections remain on this device either way.": {
    "de": "Die Synchronisierung bleibt aus, bis du sie einschaltest. Deine Sammlungen bleiben so oder so auf diesem Gerät.",
    "fr": "La synchronisation reste désactivée tant que vous ne l’activez pas. Vos collections restent sur cet appareil dans tous les cas.",
    "hy": "Համաժամեցումը անջատված է, մինչև այն միացնես։ Հավաքածուները ամեն դեպքում մնում են այս սարքում։",
    "it": "La sincronizzazione resta disattivata finché non la attivi. Le raccolte restano su questo dispositivo in ogni caso.",
    "ru": "Синхронизация выключена, пока вы её не включите. Коллекции в любом случае остаются на этом устройстве."
  },
  "Sync with": {
    "de": "Synchronisieren mit",
    "fr": "Synchroniser avec",
    "hy": "Համաժամեցնել՝",
    "it": "Sincronizza con",
    "ru": "Синхронизация через"
  },
  "Synced.": {
    "de": "Synchronisiert.",
    "fr": "Synchronisé.",
    "hy": "Համաժամեցված է։",
    "it": "Sincronizzato.",
    "ru": "Синхронизировано."
  },
  "Syncing": {
    "de": "Synchronisiere",
    "fr": "Synchronisation",
    "hy": "Համաժամեցում",
    "it": "Sincronizzazione",
    "ru": "Синхронизация"
  },
  "Syncing…": {
    "de": "Synchronisiere…",
    "fr": "Synchronisation…",
    "hy": "Համաժամեցում…",
    "it": "Sincronizzazione…",
    "ru": "Синхронизация…"
  },
  "Tags": {
    "de": "Schlagwörter",
    "fr": "Mots-clés",
    "hy": "Պիտակներ",
    "it": "Tag",
    "ru": "Метки"
  },
  "Tags, separated by commas": {
    "de": "Schlagwörter, durch Kommas getrennt",
    "fr": "Mots-clés, séparés par des virgules",
    "hy": "Պիտակներ՝ բաժանված ստորակետով",
    "it": "Tag, separati da virgole",
    "ru": "Метки через запятую"
  },
  "Test connection": {
    "de": "Verbindung prüfen",
    "fr": "Tester la connexion",
    "hy": "Ստուգել կապը",
    "it": "Prova connessione",
    "ru": "Проверить соединение"
  },
  "Test connection calls the server’s alive check.": {
    "de": "„Verbindung prüfen“ ruft die Erreichbarkeitsprüfung des Servers auf.",
    "fr": "« Tester la connexion » appelle la vérification de disponibilité du serveur.",
    "hy": "«Ստուգել կապը» կանչում է սերվերի հասանելիության ստուգումը։",
    "it": "«Prova connessione» chiama il controllo di disponibilità del server.",
    "ru": "«Проверить соединение» вызывает проверку доступности сервера."
  },
  "Text": {
    "de": "Text",
    "fr": "Texte",
    "hy": "Տեքստ",
    "it": "Testo",
    "ru": "Текст"
  },
  "That image could not be used. Choose a different photo.": {
    "de": "Dieses Bild konnte nicht verwendet werden. Wähle ein anderes Foto.",
    "fr": "Cette image n’a pas pu être utilisée. Choisissez une autre photo.",
    "hy": "Այս պատկերը չհաջողվեց օգտագործել։ Ընտրիր մեկ ուրիշ լուսանկար։",
    "it": "Questa immagine non può essere usata. Scegli un’altra foto.",
    "ru": "Это изображение не удалось использовать. Выберите другое фото."
  },
  "That photo could not be read.": {
    "de": "Dieses Foto konnte nicht gelesen werden.",
    "fr": "Cette photo n’a pas pu être lue.",
    "hy": "Այս լուսանկարը չհաջողվեց կարդալ։",
    "it": "Impossibile leggere questa foto.",
    "ru": "Не удалось прочитать это фото."
  },
  "The collection could not be deleted.": {
    "de": "Die Sammlung konnte nicht gelöscht werden.",
    "fr": "La collection n’a pas pu être supprimée.",
    "hy": "Հավաքածուն չհաջողվեց ջնջել։",
    "it": "Impossibile eliminare la raccolta.",
    "ru": "Не удалось удалить коллекцию."
  },
  "The collection could not be saved.": {
    "de": "Die Sammlung konnte nicht gesichert werden.",
    "fr": "La collection n’a pas pu être enregistrée.",
    "hy": "Հավաքածուն չհաջողվեց պահպանել։",
    "it": "Impossibile salvare la raccolta.",
    "ru": "Не удалось сохранить коллекцию."
  },
  "The downloaded photo is no longer on this device.": {
    "de": "Das heruntergeladene Foto ist nicht mehr auf diesem Gerät.",
    "fr": "La photo téléchargée n’est plus sur cet appareil.",
    "hy": "Ներբեռնված լուսանկարն այլևս այս սարքում չէ։",
    "it": "La foto scaricata non è più su questo dispositivo.",
    "ru": "Загруженное фото больше не на этом устройстве."
  },
  "The field could not be deleted.": {
    "de": "Das Feld konnte nicht gelöscht werden.",
    "fr": "Le champ n’a pas pu être supprimé.",
    "hy": "Դաշտը չհաջողվեց ջնջել։",
    "it": "Impossibile eliminare il campo.",
    "ru": "Не удалось удалить поле."
  },
  "The field could not be saved.": {
    "de": "Das Feld konnte nicht gesichert werden.",
    "fr": "Le champ n’a pas pu être enregistré.",
    "hy": "Դաշտը չհաջողվեց պահպանել։",
    "it": "Impossibile salvare il campo.",
    "ru": "Не удалось сохранить поле."
  },
  "The field could not be updated.": {
    "de": "Das Feld konnte nicht aktualisiert werden.",
    "fr": "Le champ n’a pas pu être mis à jour.",
    "hy": "Դաշտը չհաջողվեց թարմացնել։",
    "it": "Impossibile aggiornare il campo.",
    "ru": "Не удалось обновить поле."
  },
  "The fields could not be reordered.": {
    "de": "Die Felder konnten nicht neu sortiert werden.",
    "fr": "Les champs n’ont pas pu être réordonnés.",
    "hy": "Դաշտերի հերթականությունը չհաջողվեց փոխել։",
    "it": "Impossibile riordinare i campi.",
    "ru": "Не удалось изменить порядок полей."
  },
  "The first photo you add becomes the main photo.": {
    "de": "Das erste Foto, das du hinzufügst, wird das Hauptfoto.",
    "fr": "La première photo ajoutée devient la photo principale.",
    "hy": "Առաջին ավելացված լուսանկարը դառնում է գլխավորը։",
    "it": "La prima foto che aggiungi diventa la foto principale.",
    "ru": "Первое добавленное фото станет основным."
  },
  "The item could not be deleted.": {
    "de": "Das Objekt konnte nicht gelöscht werden.",
    "fr": "L’objet n’a pas pu être supprimé.",
    "hy": "Առարկան չհաջողվեց ջնջել։",
    "it": "Impossibile eliminare l’oggetto.",
    "ru": "Не удалось удалить предмет."
  },
  "The item could not be saved.": {
    "de": "Das Objekt konnte nicht gesichert werden.",
    "fr": "L’objet n’a pas pu être enregistré.",
    "hy": "Առարկան չհաջողվեց պահպանել։",
    "it": "Impossibile salvare l’oggetto.",
    "ru": "Не удалось сохранить предмет."
  },
  "The items could not be loaded.": {
    "de": "Die Objekte konnten nicht geladen werden.",
    "fr": "Les objets n’ont pas pu être chargés.",
    "hy": "Առարկաները չհաջողվեց բեռնել։",
    "it": "Impossibile caricare gli oggetti.",
    "ru": "Не удалось загрузить предметы."
  },
  "The library could not be prepared for iCloud.": {
    "de": "Die Bibliothek konnte nicht für iCloud vorbereitet werden.",
    "fr": "La bibliothèque n’a pas pu être préparée pour iCloud.",
    "hy": "Գրադարանը չհաջողվեց պատրաստել iCloud-ի համար։",
    "it": "Impossibile preparare la libreria per iCloud.",
    "ru": "Не удалось подготовить библиотеку для iCloud."
  },
  "The photo could not be uploaded.": {
    "de": "Das Foto konnte nicht hochgeladen werden.",
    "fr": "La photo n’a pas pu être envoyée.",
    "hy": "Լուսանկարը չհաջողվեց վերբեռնել։",
    "it": "Impossibile caricare la foto.",
    "ru": "Не удалось отправить фото."
  },
  "The photo is larger than 5 MB.": {
    "de": "Das Foto ist größer als 5 MB.",
    "fr": "La photo dépasse 5 Mo.",
    "hy": "Լուսանկարը 5 ՄԲ-ից մեծ է։",
    "it": "La foto supera i 5 MB.",
    "ru": "Фото больше 5 МБ."
  },
  "The photo is not a JPEG, so the server will not store it.": {
    "de": "Das Foto ist kein JPEG, deshalb speichert der Server es nicht.",
    "fr": "La photo n’est pas un JPEG, le serveur ne la stockera pas.",
    "hy": "Լուսանկարը JPEG չէ, ուստի սերվերը այն չի պահի։",
    "it": "La foto non è un JPEG, quindi il server non la salverà.",
    "ru": "Фото не в формате JPEG, сервер его не сохранит."
  },
  "The photo response was empty.": {
    "de": "Die Fotoantwort war leer.",
    "fr": "La réponse de la photo était vide.",
    "hy": "Լուսանկարի պատասխանը դատարկ էր։",
    "it": "La risposta della foto era vuota.",
    "ru": "Ответ с фото был пустым."
  },
  "The response was not HTTP.": {
    "de": "Die Antwort war kein HTTP.",
    "fr": "La réponse n’était pas HTTP.",
    "hy": "Պատասխանը HTTP չէր։",
    "it": "La risposta non era HTTP.",
    "ru": "Ответ не был HTTP."
  },
  "The server had a problem (HTTP %lld). Collector will try again.": {
    "de": "Der Server hatte ein Problem (HTTP %lld). Collector versucht es erneut.",
    "fr": "Le serveur a rencontré un problème (HTTP %lld). Collector réessaiera.",
    "hy": "Սերվերը խնդիր ունեցավ (HTTP %lld)։ Collector-ը կփորձի նորից։",
    "it": "Il server ha avuto un problema (HTTP %lld). Collector riproverà.",
    "ru": "На сервере произошла ошибка (HTTP %lld). Collector повторит попытку."
  },
  "The server is not ready.": {
    "de": "Der Server ist nicht bereit.",
    "fr": "Le serveur n’est pas prêt.",
    "hy": "Սերվերը պատրաստ չէ։",
    "it": "Il server non è pronto.",
    "ru": "Сервер не готов."
  },
  "The server returned HTML instead of JSON (HTTP %lld).": {
    "de": "Der Server hat HTML statt JSON geliefert (HTTP %lld).",
    "fr": "Le serveur a renvoyé du HTML au lieu de JSON (HTTP %lld).",
    "hy": "Սերվերը JSON-ի փոխարեն վերադարձրեց HTML (HTTP %lld)։",
    "it": "Il server ha restituito HTML invece di JSON (HTTP %lld).",
    "ru": "Сервер вернул HTML вместо JSON (HTTP %lld)."
  },
  "The server returned status %lld (%@).": {
    "de": "Der Server hat den Status %lld (%@) gemeldet.",
    "fr": "Le serveur a renvoyé le statut %lld (%@).",
    "hy": "Սերվերը վերադարձրեց %lld (%@) կարգավիճակ։",
    "it": "Il server ha restituito lo stato %lld (%@).",
    "ru": "Сервер вернул статус %lld (%@)."
  },
  "The server returned status %lld instead of 204 for the photo.": {
    "de": "Der Server hat für das Foto den Status %lld statt 204 gemeldet.",
    "fr": "Le serveur a renvoyé le statut %lld au lieu de 204 pour la photo.",
    "hy": "Սերվերը լուսանկարի համար վերադարձրեց %lld կարգավիճակ՝ 204-ի փոխարեն։",
    "it": "Il server ha restituito lo stato %lld invece di 204 per la foto.",
    "ru": "Сервер вернул для фото статус %lld вместо 204."
  },
  "The server returned status %lld.": {
    "de": "Der Server hat den Status %lld gemeldet.",
    "fr": "Le serveur a renvoyé le statut %lld.",
    "hy": "Սերվերը վերադարձրեց %lld կարգավիճակ։",
    "it": "Il server ha restituito lo stato %lld.",
    "ru": "Сервер вернул статус %lld."
  },
  "The server returned status 413. The photo is larger than 5 MB.": {
    "de": "Der Server hat den Status 413 gemeldet. Das Foto ist größer als 5 MB.",
    "fr": "Le serveur a renvoyé le statut 413. La photo dépasse 5 Mo.",
    "hy": "Սերվերը վերադարձրեց 413 կարգավիճակ։ Լուսանկարը 5 ՄԲ-ից մեծ է։",
    "it": "Il server ha restituito lo stato 413. La foto supera i 5 MB.",
    "ru": "Сервер вернул статус 413. Фото больше 5 МБ."
  },
  "The server took too long to respond. Your collections stay on this device.": {
    "de": "Der Server hat zu lange gebraucht. Deine Sammlungen bleiben auf diesem Gerät.",
    "fr": "Le serveur a mis trop de temps à répondre. Vos collections restent sur cet appareil.",
    "hy": "Սերվերը չափազանց երկար պատասխանեց։ Հավաքածուները մնում են այս սարքում։",
    "it": "Il server ha impiegato troppo tempo a rispondere. Le raccolte restano su questo dispositivo.",
    "ru": "Сервер отвечал слишком долго. Коллекции остаются на этом устройстве."
  },
  "The status could not be changed.": {
    "de": "Der Status konnte nicht geändert werden.",
    "fr": "Le statut n’a pas pu être modifié.",
    "hy": "Կարգավիճակը չհաջողվեց փոխել։",
    "it": "Impossibile cambiare lo stato.",
    "ru": "Не удалось изменить статус."
  },
  "The total could not be saved.": {
    "de": "Die Gesamtzahl konnte nicht gespeichert werden.",
    "fr": "Le total n’a pas pu être enregistré.",
    "hy": "Ընդհանուր թիվը չհաջողվեց պահել։",
    "it": "Impossibile salvare il totale.",
    "ru": "Не удалось сохранить общее число."
  },
  "This collection has no fields to show.": {
    "de": "Diese Sammlung hat keine Felder.",
    "fr": "Cette collection n’a aucun champ à afficher.",
    "hy": "Այս հավաքածուն ցուցադրելու դաշտեր չունի։",
    "it": "Questa raccolta non ha campi da mostrare.",
    "ru": "В этой коллекции нет полей."
  },
  "This device has no camera. Choose a photo from your library instead.": {
    "de": "Dieses Gerät hat keine Kamera. Wähle stattdessen ein Foto aus der Mediathek.",
    "fr": "Cet appareil n’a pas d’appareil photo. Choisissez une photo dans votre bibliothèque.",
    "hy": "Այս սարքը տեսախցիկ չունի։ Ընտրիր լուսանկար գրադարանից։",
    "it": "Questo dispositivo non ha una fotocamera. Scegli una foto dalla libreria.",
    "ru": "На этом устройстве нет камеры. Выберите фото из медиатеки."
  },
  "This field": {
    "de": "Dieses Feld",
    "fr": "Ce champ",
    "hy": "Այս դաշտը",
    "it": "Questo campo",
    "ru": "Это поле"
  },
  "This item could not be opened.": {
    "de": "Dieses Objekt konnte nicht geöffnet werden.",
    "fr": "Cet objet n’a pas pu être ouvert.",
    "hy": "Առարկան չհաջողվեց բացել։",
    "it": "Impossibile aprire questo oggetto.",
    "ru": "Не удалось открыть предмет."
  },
  "This item is no longer in the collection.": {
    "de": "Dieses Objekt ist nicht mehr in der Sammlung.",
    "fr": "Cet objet n’est plus dans la collection.",
    "hy": "Այս առարկան այլևս հավաքածուում չէ։",
    "it": "Questo oggetto non è più nella raccolta.",
    "ru": "Этого предмета больше нет в коллекции."
  },
  "Total in set": {
    "de": "Gesamt in der Serie",
    "fr": "Total dans la série",
    "hy": "Ընդամենը հավաքածուում",
    "it": "Totale nella serie",
    "ru": "Всего в наборе"
  },
  "Try All, or add an item with this status.": {
    "de": "Wähle „Alle“ oder füge ein Objekt mit diesem Status hinzu.",
    "fr": "Essayez « Tous », ou ajoutez un objet avec ce statut.",
    "hy": "Ընտրիր «Բոլորը» կամ ավելացրու այս կարգավիճակով առարկա։",
    "it": "Prova «Tutti» oppure aggiungi un oggetto con questo stato.",
    "ru": "Выберите «Все» или добавьте предмет с этим статусом."
  },
  "Turn on sync first.": {
    "de": "Schalte zuerst die Synchronisierung ein.",
    "fr": "Activez d’abord la synchronisation.",
    "hy": "Նախ միացրու համաժամեցումը։",
    "it": "Attiva prima la sincronizzazione.",
    "ru": "Сначала включите синхронизацию."
  },
  "Turning a field off hides it. The saved values stay, and they come back when you turn the field on again. Name is always on.": {
    "de": "Ein ausgeschaltetes Feld wird ausgeblendet. Die gespeicherten Werte bleiben und kommen zurück, wenn du das Feld wieder einschaltest. Name ist immer an.",
    "fr": "Désactiver un champ le masque. Les valeurs enregistrées restent et reviennent quand vous le réactivez. Le nom est toujours activé.",
    "hy": "Անջատված դաշտը թաքնվում է։ Պահված արժեքները մնում են և վերադառնում են, երբ դաշտը նորից միացնես։ Անունը միշտ միացված է։",
    "it": "Disattivare un campo lo nasconde. I valori salvati restano e tornano quando lo riattivi. Il nome è sempre attivo.",
    "ru": "Выключенное поле скрывается. Сохранённые значения остаются и возвращаются, когда поле снова включают. Название всегда включено."
  },
  "Type": {
    "de": "Typ",
    "fr": "Type",
    "hy": "Տեսակ",
    "it": "Tipo",
    "ru": "Тип"
  },
  "Untitled": {
    "de": "Ohne Titel",
    "fr": "Sans titre",
    "hy": "Անվերնագիր",
    "it": "Senza titolo",
    "ru": "Без названия"
  },
  "Used for every item. Changing it updates the whole set.": {
    "de": "Gilt für jedes Objekt. Eine Änderung aktualisiert die ganze Serie.",
    "fr": "S’applique à chaque objet. Le modifier met à jour toute la série.",
    "hy": "Գործում է յուրաքանչյուր առարկայի համար։ Փոփոխությունը թարմացնում է ամբողջ շարքը։",
    "it": "Vale per ogni oggetto. Modificarlo aggiorna l’intera serie.",
    "ru": "Используется для каждого предмета. Изменение обновляет весь набор."
  },
  "User key": {
    "de": "Benutzerschlüssel",
    "fr": "Clé utilisateur",
    "hy": "Օգտատիրոջ բանալի",
    "it": "Chiave utente",
    "ru": "Ключ пользователя"
  },
  "Wanted": {
    "de": "Gesucht",
    "fr": "Recherché",
    "hy": "Ուզում եմ",
    "it": "Desiderato",
    "ru": "Хочу"
  },
  "Wrong key. The server said %@.": {
    "de": "Falscher Schlüssel. Der Server sagte %@.",
    "fr": "Mauvaise clé. Le serveur a répondu %@.",
    "hy": "Սխալ բանալի։ Սերվերն ասաց՝ %@.",
    "it": "Chiave errata. Il server ha risposto %@.",
    "ru": "Неверный ключ. Сервер ответил: %@."
  },
  "github.com/RRZQ-Europe/collector": {
    "de": "github.com/RRZQ-Europe/collector",
    "fr": "github.com/RRZQ-Europe/collector",
    "hy": "github.com/RRZQ-Europe/collector",
    "it": "github.com/RRZQ-Europe/collector",
    "ru": "github.com/RRZQ-Europe/collector"
  },
  "Year": {
    "de": "Jahr",
    "fr": "Année",
    "hy": "Տարի",
    "it": "Anno",
    "ru": "Год"
  },
  "Yes": {
    "de": "Ja",
    "fr": "Oui",
    "hy": "Այո",
    "it": "Sì",
    "ru": "Да"
  },
  "Yes/No": {
    "de": "Ja/Nein",
    "fr": "Oui/Non",
    "hy": "Այո/Ոչ",
    "it": "Sì/No",
    "ru": "Да/Нет"
  },
  "%lld items": {},
  "%lld owned": {},
  "%lld wanted": {}
}