package com.myvault.files;
import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Transient;
import jakarta.persistence.Table;
import java.time.Instant;

@Entity
@Table(name = "vault_items")
public class VaultFile {
	@Id
	@Column(length = 36)
	private String id;

	@Column(name = "user_id", nullable = false)
	private Long userId;

	@Column(name = "item_type", nullable = false)
	private String itemType;

	@Column(nullable = false)
	private String title;

	@Column(name = "file_name")
	private String fileName;

	@Column(name = "mime_type")
	private String mimeType;

	@Column(name = "size_bytes")
	private Long sizeBytes = 0L;

	@Column(name = "folder_id")
	private String folderId;

	@Column(name = "vault_id")
	private String vaultId;

	@Column(length = 40)
	private String subcategory;

	@Column(columnDefinition = "TEXT")
	private String description;

	@Column(name = "is_favorite")
	private boolean favorite;

	@Column(name = "is_deleted")
	private boolean deleted;

	@Column(name = "created_at")
	private Instant createdAt = Instant.now();

	@Column(name = "updated_at")
	private Instant updatedAt = Instant.now();

	@Transient
	@JsonIgnore
	private boolean contentAvailable;

	@JsonProperty("hasContent")
	public boolean isHasContent() {
		return contentAvailable;
	}

	public void setHasContent(boolean value) { contentAvailable = value; }

	public String getId() { return id; }
	public void setId(String value) { id = value; }
	public Long getUserId() { return userId; }
	public void setUserId(Long value) { userId = value; }
	public String getItemType() { return itemType; }
	public void setItemType(String value) { itemType = value; }
	public String getTitle() { return title; }
	public void setTitle(String value) { title = value; }
	public String getFileName() { return fileName; }
	public void setFileName(String value) { fileName = value; }
	public String getMimeType() { return mimeType; }
	public void setMimeType(String value) { mimeType = value; }
	public Long getSizeBytes() { return sizeBytes; }
	public void setSizeBytes(Long value) { sizeBytes = value; }
	public String getFolderId() { return folderId; }
	public void setFolderId(String value) { folderId = value; }
	public String getVaultId() { return vaultId; }
	public void setVaultId(String value) { vaultId = value; }
	public String getSubcategory() { return subcategory; }
	public void setSubcategory(String value) { subcategory = value; }
	public String getDescription() { return description; }
	public void setDescription(String value) { description = value; }
	public boolean isFavorite() { return favorite; }
	public void setFavorite(boolean value) { favorite = value; }
	public boolean isDeleted() { return deleted; }
	public void setDeleted(boolean value) { deleted = value; }
	public Instant getCreatedAt() { return createdAt; }
	public void setCreatedAt(Instant value) { createdAt = value; }
	public Instant getUpdatedAt() { return updatedAt; }
	public void setUpdatedAt(Instant value) { updatedAt = value; }
}
