package com.myvault.bookmarks;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;

@Entity
@Table(name = "bookmarks")
public class Bookmark {
  @Id
  @Column(length = 36)
  private String id;

  @Column(name = "user_id", nullable = false)
  private Long userId;

  @Column(nullable = false)
  private String title;

  @Column(nullable = false, length = 2048)
  private String url;

  @Column(columnDefinition = "TEXT")
  private String description;

  @Column(length = 40)
  private String category = "Other";

  @Column(name = "is_favorite", nullable = false)
  private boolean favorite;

  @Column(name = "is_deleted", nullable = false)
  private boolean deleted;

  @Column(name = "vault_id", length = 36)
  private String vaultId;

  @Column(name = "created_at", nullable = false)
  private Instant createdAt = Instant.now();

  @Column(name = "updated_at", nullable = false)
  private Instant updatedAt = Instant.now();

  public String getId() { return id; }
  public void setId(String value) { id = value; }
  public Long getUserId() { return userId; }
  public void setUserId(Long value) { userId = value; }
  public String getTitle() { return title; }
  public void setTitle(String value) { title = value; }
  public String getUrl() { return url; }
  public void setUrl(String value) { url = value; }
  public String getDescription() { return description; }
  public void setDescription(String value) { description = value; }
  public String getCategory() { return category; }
  public void setCategory(String value) { category = value; }
  public boolean isFavorite() { return favorite; }
  public void setFavorite(boolean value) { favorite = value; }
  public boolean isDeleted() { return deleted; }
  public void setDeleted(boolean value) { deleted = value; }
  public String getVaultId() { return vaultId; }
  public void setVaultId(String value) { vaultId = value; }
  public Instant getCreatedAt() { return createdAt; }
  public void setCreatedAt(Instant value) { createdAt = value; }
  public Instant getUpdatedAt() { return updatedAt; }
  public void setUpdatedAt(Instant value) { updatedAt = value; }
}
