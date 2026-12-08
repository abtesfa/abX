package com.myvault.user;
import jakarta.persistence.*;
import java.time.Instant;
@Entity @Table(name="users")
public class User {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) private Long id;
 @Column(name="full_name", nullable=false) private String fullName;
 @Column(nullable=false, unique=true) private String email;
 @Column(name="password_hash", nullable=false) private String passwordHash;
 @Column(name="created_at") private Instant createdAt=Instant.now();
 @Lob @Column(name="profile_image", columnDefinition="LONGBLOB") private byte[] profileImage;
 @Column(name="profile_image_mime", length=80) private String profileImageMime;
 public Long getId(){return id;} public String getFullName(){return fullName;} public void setFullName(String v){fullName=v;}
 public String getEmail(){return email;} public void setEmail(String v){email=v;}
 public String getPasswordHash(){return passwordHash;} public void setPasswordHash(String v){passwordHash=v;}
 public byte[] getProfileImage(){return profileImage;} public void setProfileImage(byte[] v){profileImage=v;}
 public String getProfileImageMime(){return profileImageMime;} public void setProfileImageMime(String v){profileImageMime=v;}
}
