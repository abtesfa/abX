package com.myvault.tasks;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.time.LocalDateTime;

@Entity
@Table(name = "tasks")
public class Task {
  @Id
  @Column(length = 36)
  private String id;

  @Column(name = "user_id", nullable = false)
  private Long userId;

  @Column(nullable = false)
  private String title;

  @Column(columnDefinition = "TEXT")
  private String description;

  @Column(name = "due_at")
  private LocalDateTime dueAt;

  private String priority = "normal";
  @Column(name = "estimated_duration_minutes")
  private Integer estimatedDurationMinutes;
  private boolean completed = false;

  @Column(name = "is_deleted", nullable = false)
  private boolean deleted = false;

  @Column(name = "linked_item_id")
  private String linkedItemId;

  @Column(name = "linked_item_type")
  private String linkedItemType;

  @Column(name = "vault_id", length = 36)
  private String vaultId;

  @Column(name = "created_at")
  private Instant createdAt = Instant.now();
  @Column(name = "updated_at")
  private Instant updatedAt = Instant.now();

  public Task() {}
  public String getId() { return id; }
  public void setId(String value) { id = value; }
  public Long getUserId() { return userId; }
  public void setUserId(Long value) { userId = value; }
  public String getTitle() { return title; }
  public void setTitle(String value) { title = value; }
  public String getDescription() { return description; }
  public void setDescription(String value) { description = value; }
  public LocalDateTime getDueAt() { return dueAt; }
  public void setDueAt(LocalDateTime value) { dueAt = value; }
  public String getPriority() { return priority; }
  public void setPriority(String value) { priority = value; }
  public Integer getEstimatedDurationMinutes() { return estimatedDurationMinutes; }
  public void setEstimatedDurationMinutes(Integer value) { estimatedDurationMinutes = value; }
  public boolean isCompleted() { return completed; }
  public void setCompleted(boolean value) { completed = value; }
  public boolean isDeleted() { return deleted; }
  public void setDeleted(boolean value) { deleted = value; }
  public String getLinkedItemId() { return linkedItemId; }
  public void setLinkedItemId(String value) { linkedItemId = value; }
  public String getLinkedItemType() { return linkedItemType; }
  public void setLinkedItemType(String value) { linkedItemType = value; }
  public String getVaultId() { return vaultId; }
  public void setVaultId(String value) { vaultId = value; }
  public Instant getCreatedAt() { return createdAt; }
  public void setCreatedAt(Instant value) { createdAt = value; }
  public Instant getUpdatedAt() { return updatedAt; }
  public void setUpdatedAt(Instant value) { updatedAt = value; }
}
