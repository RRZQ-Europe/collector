-- Import via phpMyAdmin (or let install.php run it).
-- No foreign keys on purpose: records may arrive in any order.
-- Every table: PRIMARY KEY (user_key_hash, id), INDEX (user_key_hash, updatedAt).

CREATE TABLE IF NOT EXISTS `collections` (
  user_key_hash CHAR(64) CHARACTER SET ascii NOT NULL,
  id CHAR(36) CHARACTER SET ascii NOT NULL,
  createdAt DATETIME(3) NOT NULL,
  updatedAt DATETIME(3) NOT NULL,
  deletedAt DATETIME(3) NULL,
  extra TEXT NULL,
  name VARCHAR(255) NOT NULL,
  totalInSet DOUBLE NULL,
  PRIMARY KEY (user_key_hash, id),
  KEY idx_user_updated (user_key_hash, updatedAt)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `fields` (
  user_key_hash CHAR(64) CHARACTER SET ascii NOT NULL,
  id CHAR(36) CHARACTER SET ascii NOT NULL,
  createdAt DATETIME(3) NOT NULL,
  updatedAt DATETIME(3) NOT NULL,
  deletedAt DATETIME(3) NULL,
  extra TEXT NULL,
  collectionId CHAR(36) CHARACTER SET ascii NOT NULL,
  `key` VARCHAR(100) NOT NULL,
  label VARCHAR(255) NOT NULL,
  typeRaw VARCHAR(20) NOT NULL,
  isBuiltIn TINYINT(1) NOT NULL,
  isEnabled TINYINT(1) NOT NULL,
  sortOrder INT NOT NULL,
  dropdownOptions TEXT NULL,
  PRIMARY KEY (user_key_hash, id),
  KEY idx_user_updated (user_key_hash, updatedAt)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `items` (
  user_key_hash CHAR(64) CHARACTER SET ascii NOT NULL,
  id CHAR(36) CHARACTER SET ascii NOT NULL,
  createdAt DATETIME(3) NOT NULL,
  updatedAt DATETIME(3) NOT NULL,
  deletedAt DATETIME(3) NULL,
  extra TEXT NULL,
  collectionId CHAR(36) CHARACTER SET ascii NOT NULL,
  statusRaw VARCHAR(20) NOT NULL,
  PRIMARY KEY (user_key_hash, id),
  KEY idx_user_updated (user_key_hash, updatedAt)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `values` (
  user_key_hash CHAR(64) CHARACTER SET ascii NOT NULL,
  id CHAR(36) CHARACTER SET ascii NOT NULL,
  createdAt DATETIME(3) NOT NULL,
  updatedAt DATETIME(3) NOT NULL,
  deletedAt DATETIME(3) NULL,
  extra TEXT NULL,
  itemId CHAR(36) CHARACTER SET ascii NOT NULL,
  fieldId CHAR(36) CHARACTER SET ascii NOT NULL,
  stringValue TEXT NULL,
  numberValue DOUBLE NULL,
  dateValue DATETIME(3) NULL,
  boolValue TINYINT(1) NULL,
  PRIMARY KEY (user_key_hash, id),
  KEY idx_user_updated (user_key_hash, updatedAt)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `photos` (
  user_key_hash CHAR(64) CHARACTER SET ascii NOT NULL,
  id CHAR(36) CHARACTER SET ascii NOT NULL,
  createdAt DATETIME(3) NOT NULL,
  updatedAt DATETIME(3) NOT NULL,
  deletedAt DATETIME(3) NULL,
  extra TEXT NULL,
  itemId CHAR(36) CHARACTER SET ascii NOT NULL,
  sortOrder INT NOT NULL,
  PRIMARY KEY (user_key_hash, id),
  KEY idx_user_updated (user_key_hash, updatedAt)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;