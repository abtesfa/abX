USE myvault;

ALTER TABLE notes
  ADD COLUMN vault_id CHAR(36) NULL;

ALTER TABLE vault_items
  ADD COLUMN vault_id CHAR(36) NULL;

ALTER TABLE folders
  ADD COLUMN vault_id CHAR(36) NULL;

ALTER TABLE collections
  ADD COLUMN vault_id CHAR(36) NULL;

ALTER TABLE bookmarks
  ADD COLUMN vault_id CHAR(36) NULL,
  ADD COLUMN is_deleted BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE tasks
  ADD COLUMN is_deleted BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE comments
  ADD COLUMN vault_id CHAR(36) NULL,
  ADD COLUMN parent_comment_id CHAR(36) NULL,
  ADD COLUMN author_name VARCHAR(160) NOT NULL DEFAULT 'You',
  ADD COLUMN updated_at TIMESTAMP NULL,
  ADD COLUMN deleted_at TIMESTAMP NULL,
  ADD COLUMN sync_status VARCHAR(20) NOT NULL DEFAULT 'synced',
  ADD COLUMN version INT NOT NULL DEFAULT 1;

UPDATE comments c
JOIN users u ON u.id = c.user_id
SET c.author_name = u.full_name
WHERE c.author_name = 'You';

CREATE INDEX idx_comments_item_parent_created
  ON comments(item_id, item_type, parent_comment_id, created_at);

CREATE INDEX idx_comments_vault ON comments(vault_id);
CREATE INDEX idx_notes_vault ON notes(vault_id);
CREATE INDEX idx_items_vault ON vault_items(vault_id);
CREATE INDEX idx_folders_vault ON folders(vault_id);
CREATE INDEX idx_bookmarks_vault ON bookmarks(vault_id);

CREATE TABLE vaults (
  id CHAR(36) PRIMARY KEY,
  owner_user_id BIGINT NOT NULL,
  name VARCHAR(255) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_vault_owner FOREIGN KEY(owner_user_id) REFERENCES users(id)
);

CREATE TABLE vault_members (
  vault_id CHAR(36) NOT NULL,
  user_id BIGINT NOT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'active',
  role VARCHAR(30) NOT NULL DEFAULT 'member',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY(vault_id, user_id),
  CONSTRAINT fk_vault_member_vault FOREIGN KEY(vault_id)
    REFERENCES vaults(id) ON DELETE CASCADE,
  CONSTRAINT fk_vault_member_user FOREIGN KEY(user_id) REFERENCES users(id),
  INDEX idx_vault_members_user_status(user_id, status)
);
