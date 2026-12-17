CREATE DATABASE IF NOT EXISTS myvault CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE myvault;
CREATE TABLE IF NOT EXISTS users (id BIGINT PRIMARY KEY AUTO_INCREMENT,full_name VARCHAR(160) NOT NULL,email VARCHAR(190) NOT NULL UNIQUE,password_hash VARCHAR(255) NOT NULL,profile_image LONGBLOB NULL,profile_image_mime VARCHAR(80) NULL,created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP);
CREATE TABLE IF NOT EXISTS vault_items (id VARCHAR(36) PRIMARY KEY,user_id BIGINT NOT NULL,item_type VARCHAR(30) NOT NULL,title VARCHAR(255) NOT NULL,description TEXT,file_name VARCHAR(255),mime_type VARCHAR(150),storage_path VARCHAR(1000),file_content LONGBLOB NULL,subcategory VARCHAR(40),size_bytes BIGINT DEFAULT 0,folder_id CHAR(36),vault_id CHAR(36),is_favorite BOOLEAN DEFAULT FALSE,is_deleted BOOLEAN DEFAULT FALSE,created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,CONSTRAINT fk_items_user FOREIGN KEY(user_id) REFERENCES users(id),INDEX idx_items_user_type(user_id,item_type),INDEX idx_items_user_deleted(user_id,is_deleted),INDEX idx_items_vault(vault_id));
CREATE TABLE IF NOT EXISTS notes (id CHAR(36) PRIMARY KEY,user_id BIGINT NOT NULL,title VARCHAR(255) NOT NULL,content LONGTEXT,category VARCHAR(40) NOT NULL DEFAULT 'Personal',description TEXT,is_favorite BOOLEAN DEFAULT FALSE,is_deleted BOOLEAN DEFAULT FALSE,vault_id CHAR(36),created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,CONSTRAINT fk_notes_user FOREIGN KEY(user_id) REFERENCES users(id),INDEX idx_notes_vault(vault_id));
CREATE TABLE IF NOT EXISTS folders (id CHAR(36) PRIMARY KEY,user_id BIGINT NOT NULL,name VARCHAR(255) NOT NULL,parent_id CHAR(36),vault_id CHAR(36),is_deleted BOOLEAN DEFAULT FALSE,created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,CONSTRAINT fk_folders_user FOREIGN KEY(user_id) REFERENCES users(id),INDEX idx_folders_vault(vault_id));
CREATE TABLE IF NOT EXISTS comments (id CHAR(36) PRIMARY KEY,user_id BIGINT NOT NULL,item_id CHAR(36) NOT NULL,item_type VARCHAR(30) NOT NULL,vault_id CHAR(36),parent_comment_id CHAR(36),author_name VARCHAR(160) NOT NULL,body TEXT NOT NULL,created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,updated_at TIMESTAMP NULL,deleted_at TIMESTAMP NULL,sync_status VARCHAR(20) NOT NULL DEFAULT 'synced',version INT NOT NULL DEFAULT 1,CONSTRAINT fk_comments_user FOREIGN KEY(user_id) REFERENCES users(id),CONSTRAINT fk_comments_parent FOREIGN KEY(parent_comment_id) REFERENCES comments(id),INDEX idx_comments_item(item_id,item_type),INDEX idx_comments_item_parent_created(item_id,item_type,parent_comment_id,created_at),INDEX idx_comments_vault(vault_id));
CREATE TABLE IF NOT EXISTS tasks (id CHAR(36) PRIMARY KEY,user_id BIGINT NOT NULL,title VARCHAR(255) NOT NULL,description TEXT,due_at DATETIME NULL,priority VARCHAR(20) DEFAULT 'normal',estimated_duration_minutes INT NULL,completed BOOLEAN DEFAULT FALSE,linked_item_id CHAR(36),linked_item_type VARCHAR(30),vault_id CHAR(36),created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,is_deleted BOOLEAN NOT NULL DEFAULT FALSE,CONSTRAINT fk_tasks_user FOREIGN KEY(user_id) REFERENCES users(id),INDEX idx_tasks_due(user_id,due_at,completed));
CREATE TABLE IF NOT EXISTS reminders (id CHAR(36) PRIMARY KEY,user_id BIGINT NOT NULL,task_id CHAR(36) NOT NULL,scheduled_at DATETIME NOT NULL,enabled BOOLEAN DEFAULT TRUE,created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,CONSTRAINT fk_reminders_user FOREIGN KEY(user_id) REFERENCES users(id),CONSTRAINT fk_reminders_task FOREIGN KEY(task_id) REFERENCES tasks(id) ON DELETE CASCADE,INDEX idx_reminders_schedule(user_id,scheduled_at,enabled));
CREATE TABLE IF NOT EXISTS collections (id CHAR(36) PRIMARY KEY,user_id BIGINT NOT NULL,name VARCHAR(255) NOT NULL,description TEXT,vault_id CHAR(36),is_deleted BOOLEAN NOT NULL DEFAULT FALSE,created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,CONSTRAINT fk_collections_user FOREIGN KEY(user_id) REFERENCES users(id));
CREATE TABLE IF NOT EXISTS collection_items (collection_id CHAR(36) NOT NULL,item_id CHAR(36) NOT NULL,item_type VARCHAR(30) NOT NULL,created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,PRIMARY KEY(collection_id,item_id,item_type),CONSTRAINT fk_collection_items_collection FOREIGN KEY(collection_id) REFERENCES collections(id) ON DELETE CASCADE);
CREATE TABLE IF NOT EXISTS bookmarks (id CHAR(36) PRIMARY KEY,user_id BIGINT NOT NULL,title VARCHAR(255) NOT NULL,url VARCHAR(2048) NOT NULL,description TEXT,category VARCHAR(40) NOT NULL DEFAULT 'Other',is_favorite BOOLEAN DEFAULT FALSE,is_deleted BOOLEAN NOT NULL DEFAULT FALSE,vault_id CHAR(36),created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,CONSTRAINT fk_bookmarks_user FOREIGN KEY(user_id) REFERENCES users(id),INDEX idx_bookmarks_vault(vault_id));
CREATE TABLE IF NOT EXISTS sync_changes (id BIGINT PRIMARY KEY AUTO_INCREMENT,user_id BIGINT NOT NULL,entity_type VARCHAR(40) NOT NULL,entity_id VARCHAR(64) NOT NULL,operation VARCHAR(20) NOT NULL,payload JSON,created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,synced_at TIMESTAMP NULL,CONSTRAINT fk_sync_user FOREIGN KEY(user_id) REFERENCES users(id));
CREATE TABLE IF NOT EXISTS vaults (id CHAR(36) PRIMARY KEY,owner_user_id BIGINT NOT NULL,name VARCHAR(255) NOT NULL,description TEXT,is_personal BOOLEAN NOT NULL DEFAULT FALSE,is_deleted BOOLEAN NOT NULL DEFAULT FALSE,created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,CONSTRAINT fk_vault_owner FOREIGN KEY(owner_user_id) REFERENCES users(id));
CREATE TABLE IF NOT EXISTS vault_members (vault_id CHAR(36) NOT NULL,user_id BIGINT NOT NULL,status VARCHAR(20) NOT NULL DEFAULT 'active',role VARCHAR(30) NOT NULL DEFAULT 'member',created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,PRIMARY KEY(vault_id,user_id),CONSTRAINT fk_vault_member_vault FOREIGN KEY(vault_id) REFERENCES vaults(id) ON DELETE CASCADE,CONSTRAINT fk_vault_member_user FOREIGN KEY(user_id) REFERENCES users(id),INDEX idx_vault_members_user_status(user_id,status));


CREATE TABLE IF NOT EXISTS password_reset_tokens (
  id BIGINT PRIMARY KEY AUTO_INCREMENT,
  user_id BIGINT NOT NULL,
  token_hash CHAR(64) NOT NULL,
  expires_at TIMESTAMP NOT NULL,
  used_at TIMESTAMP NULL,
  attempt_count INT NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_password_reset_user
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_password_reset_user (user_id, created_at),
  INDEX idx_password_reset_expiry (expires_at)
);


CREATE TABLE IF NOT EXISTS vault_file_content (
  id CHAR(36) PRIMARY KEY,
  file_content LONGBLOB NOT NULL,
  CONSTRAINT fk_vault_file_content_item
    FOREIGN KEY (id) REFERENCES vault_items(id) ON DELETE CASCADE
);


CREATE TABLE IF NOT EXISTS reading_sessions (
  id VARCHAR(36) PRIMARY KEY,
  user_id BIGINT NOT NULL,
  task_id VARCHAR(36) NULL,
  linked_item_id VARCHAR(255) NULL,
  linked_item_type VARCHAR(40) NULL,
  started_at DATETIME(6) NOT NULL,
  ended_at DATETIME(6) NULL,
  duration_seconds INT NOT NULL DEFAULT 0,
  status VARCHAR(20) NOT NULL DEFAULT 'running',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
    ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_reading_sessions_user
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_reading_sessions_task
    FOREIGN KEY (task_id) REFERENCES tasks(id) ON DELETE CASCADE,
  INDEX idx_reading_sessions_user_started (user_id, started_at)
);

CREATE TABLE IF NOT EXISTS refresh_tokens (
  token_hash CHAR(64) PRIMARY KEY,
  family_id CHAR(36) NOT NULL,
  user_id BIGINT NOT NULL,
  expires_at TIMESTAMP(6) NOT NULL,
  revoked_at TIMESTAMP(6) NULL,
  replaced_by_hash CHAR(64) NULL,
  created_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  CONSTRAINT fk_refresh_tokens_user
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_refresh_tokens_family (family_id),
  INDEX idx_refresh_tokens_user (user_id),
  INDEX idx_refresh_tokens_expiry (expires_at)
);
