package com.myvault.comments;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Index;
import jakarta.persistence.Table;
import java.time.Instant;

@Entity
@Table(name = "comments", indexes = {
    @Index(name = "idx_comments_item_parent_created",
        columnList = "item_id,item_type,parent_comment_id,created_at"),
    @Index(name = "idx_comments_vault", columnList = "vault_id")
})
public class Comment {
  @Id
  @Column(length = 36)
  private String id;

  @Column(name = "user_id", nullable = false)
  private Long userId;

  @Column(name = "author_name", nullable = false, length = 160)
  private String authorName;

  @Column(name = "item_id", nullable = false, length = 36)
  private String itemId;

  @Column(name = "item_type", nullable = false, length = 30)
  private String itemType;

  @Column(name = "vault_id", length = 64)
  private String vaultId;

  @Column(name = "parent_comment_id", length = 36)
  private String parentCommentId;

  @Column(nullable = false, columnDefinition = "TEXT")
  private String body;

  @Column(name = "created_at", nullable = false)
  private Instant createdAt = Instant.now();

  @Column(name = "updated_at")
  private Instant updatedAt;

  @Column(name = "deleted_at")
  private Instant deletedAt;

  @Column(name = "sync_status", nullable = false, length = 20)
  private String syncStatus = "synced";

  @Column(nullable = false)
  private int version = 1;

  public String getId() { return id; }
  public void setId(String value) { id = value; }
  public Long getUserId() { return userId; }
  public void setUserId(Long value) { userId = value; }
  public String getAuthorName() { return authorName; }
  public void setAuthorName(String value) { authorName = value; }
  public String getItemId() { return itemId; }
  public void setItemId(String value) { itemId = value; }
  public String getItemType() { return itemType; }
  public void setItemType(String value) { itemType = value; }
  public String getVaultId() { return vaultId; }
  public void setVaultId(String value) { vaultId = value; }
  public String getParentCommentId() { return parentCommentId; }
  public void setParentCommentId(String value) { parentCommentId = value; }
  public String getBody() { return body; }
  public void setBody(String value) { body = value; }
  public Instant getCreatedAt() { return createdAt; }
  public void setCreatedAt(Instant value) { createdAt = value; }
  public Instant getUpdatedAt() { return updatedAt; }
  public void setUpdatedAt(Instant value) { updatedAt = value; }
  public Instant getDeletedAt() { return deletedAt; }
  public void setDeletedAt(Instant value) { deletedAt = value; }
  public String getSyncStatus() { return syncStatus; }
  public void setSyncStatus(String value) { syncStatus = value; }
  public int getVersion() { return version; }
  public void setVersion(int value) { version = value; }
}
