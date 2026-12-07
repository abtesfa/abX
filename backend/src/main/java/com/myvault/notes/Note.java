package com.myvault.notes;
import jakarta.persistence.*;
import java.time.Instant;
@Entity @Table(name="notes")
public class Note {
 @Id @Column(length=36) private String id;
 @Column(name="user_id", nullable=false) private Long userId;
 @Column(nullable=false) private String title;
 @Lob private String content;
 @Column(length=40) private String category="Personal";
 @Column(columnDefinition="TEXT") private String description;
 @Column(name="is_favorite") private boolean favorite;
 @Column(name="is_deleted") private boolean deleted;
 @Column(name="vault_id", length=36) private String vaultId;
 @Column(name="created_at") private Instant createdAt=Instant.now();
 @Column(name="updated_at") private Instant updatedAt=Instant.now();
 public String getId(){return id;} public void setId(String v){id=v;}
 public Long getUserId(){return userId;} public void setUserId(Long v){userId=v;}
 public String getTitle(){return title;} public void setTitle(String v){title=v;}
 public String getContent(){return content;} public void setContent(String v){content=v;}
 public String getCategory(){return category;} public void setCategory(String v){category=v;}
 public String getDescription(){return description;} public void setDescription(String v){description=v;}
 public boolean isFavorite(){return favorite;} public void setFavorite(boolean v){favorite=v;}
 public boolean isDeleted(){return deleted;} public void setDeleted(boolean v){deleted=v;}
 public String getVaultId(){return vaultId;} public void setVaultId(String v){vaultId=v;}
 public Instant getCreatedAt(){return createdAt;} public void setCreatedAt(Instant v){createdAt=v;}
 public Instant getUpdatedAt(){return updatedAt;} public void setUpdatedAt(Instant v){updatedAt=v;}
}
