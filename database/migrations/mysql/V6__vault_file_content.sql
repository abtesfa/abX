USE myvault;

CREATE TABLE IF NOT EXISTS vault_file_content (
  id VARCHAR(36) PRIMARY KEY,
  file_content LONGBLOB NOT NULL,
  CONSTRAINT fk_vault_file_content_item
    FOREIGN KEY (id) REFERENCES vault_items(id) ON DELETE CASCADE
);

-- Preserve any file bytes stored by an earlier schema revision.
INSERT IGNORE INTO vault_file_content (id, file_content)
SELECT id, file_content
FROM vault_items
WHERE file_content IS NOT NULL;
