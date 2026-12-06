package com.myvault.files;
import jakarta.persistence.*;
import java.time.Instant;
@Entity @Table(name="vault_items")
public class VaultFile {
 @Id @Column(length=36) private String id;
 @Column(name="user_id", nullable=false) private Long userId;
 @Column(name="item_type", nullable=false) private String itemType;
 @Column(nullable=false) private String title;
 @Column(name="file_name") private String fileName;
 @Column(name="mime_type") private String mimeType;
 @Column(name="size_bytes") private Long sizeBytes=0L;
 @Column(name="folder_id") private String folderId;
 @Column(name="is_favorite") private boolean favorite;
 @Column(name="is_deleted") private boolean deleted;
 @Column(name="updated_at") private Instant updatedAt=Instant.now();
 public String getId(){return id;} public void setId(String v){id=v;}
 public Long getUserId(){return userId;} public void setUserId(Long v){userId=v;}
 public String getItemType(){return itemType;} public void setItemType(String v){itemType=v;}
 public String getTitle(){return title;} public void setTitle(String v){title=v;}
 public String getFileName(){return fileName;} public void setFileName(String v){fileName=v;}
 public String getMimeType(){return mimeType;} public void setMimeType(String v){mimeType=v;}
 public Long getSizeBytes(){return sizeBytes;} public void setSizeBytes(Long v){sizeBytes=v;}
 public String getFolderId(){return folderId;} public void setFolderId(String v){folderId=v;}
 public boolean isFavorite(){return favorite;} public void setFavorite(boolean v){favorite=v;}
 public boolean isDeleted(){return deleted;} public void setDeleted(boolean v){deleted=v;}
 public Instant getUpdatedAt(){return updatedAt;} public void setUpdatedAt(Instant v){updatedAt=v;}
}
