package com.myvault.profile;

import com.myvault.user.User;
import com.myvault.user.UserRepository;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.io.IOException;
import java.util.Map;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/users/me")
public class UserProfileController {
  private final UserRepository users;
  private final PasswordEncoder passwords;
  private final JdbcTemplate jdbc;

  public UserProfileController(
      UserRepository users,
      PasswordEncoder passwords,
      JdbcTemplate jdbc
  ) {
    this.users = users;
    this.passwords = passwords;
    this.jdbc = jdbc;
  }

  private User current(String principal) {
    return users.findById(Long.valueOf(principal))
        .orElseThrow(() -> new ResponseStatusException(
            HttpStatus.NOT_FOUND, "User not found"));
  }

  @GetMapping
  public Map<String, Object> profile(
      @AuthenticationPrincipal String principal
  ) {
    User user = current(principal);
    return Map.of(
        "userId", user.getId(),
        "fullName", user.getFullName(),
        "email", user.getEmail(),
        "hasProfileImage", user.getProfileImage() != null
    );
  }

  public record ProfileUpdate(
      @NotBlank @Size(max = 160) String fullName,
      @NotBlank @Email @Size(max = 190) String email
  ) {}

  @PutMapping
  public Map<String, Object> updateProfile(
      @AuthenticationPrincipal String principal,
      @Valid @RequestBody ProfileUpdate request
  ) {
    User user = current(principal);
    String normalizedEmail = request.email().trim().toLowerCase();
    users.findByEmail(normalizedEmail).ifPresent(existing -> {
      if (!existing.getId().equals(user.getId())) {
        throw new ResponseStatusException(
            HttpStatus.CONFLICT, "That email address is already in use.");
      }
    });

    user.setFullName(request.fullName().trim());
    user.setEmail(normalizedEmail);
    users.save(user);
    return Map.of(
        "userId", user.getId(),
        "fullName", user.getFullName(),
        "email", user.getEmail(),
        "hasProfileImage", user.getProfileImage() != null
    );
  }

  @PostMapping(value = "/avatar", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  public Map<String, String> uploadAvatar(
      @AuthenticationPrincipal String principal,
      @RequestPart("file") MultipartFile file
  ) throws IOException {
    if (file.isEmpty()) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "Choose an image first");
    }
    if (file.getSize() > 5 * 1024 * 1024) {
      throw new ResponseStatusException(
          HttpStatus.PAYLOAD_TOO_LARGE,
          "Profile image must be 5 MB or smaller");
    }
    byte[] image = file.getBytes();
    String mime = detectImageMime(image);
    if (mime == null) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST,
          "Only JPG, PNG, or WebP images are supported");
    }

    User user = current(principal);
    user.setProfileImage(image);
    user.setProfileImageMime(mime);
    users.save(user);
    return Map.of("message", "Profile photo updated");
  }

  private String detectImageMime(byte[] image) {
    if (image.length >= 3
        && (image[0] & 0xff) == 0xff
        && (image[1] & 0xff) == 0xd8
        && (image[2] & 0xff) == 0xff) {
      return "image/jpeg";
    }
    if (image.length >= 8
        && (image[0] & 0xff) == 0x89
        && image[1] == 0x50
        && image[2] == 0x4e
        && image[3] == 0x47
        && image[4] == 0x0d
        && image[5] == 0x0a
        && image[6] == 0x1a
        && image[7] == 0x0a) {
      return "image/png";
    }
    if (image.length >= 12
        && image[0] == 'R'
        && image[1] == 'I'
        && image[2] == 'F'
        && image[3] == 'F'
        && image[8] == 'W'
        && image[9] == 'E'
        && image[10] == 'B'
        && image[11] == 'P') {
      return "image/webp";
    }
    return null;
  }

  @GetMapping("/avatar")
  public ResponseEntity<byte[]> avatar(
      @AuthenticationPrincipal String principal
  ) {
    User user = current(principal);
    if (user.getProfileImage() == null) {
      return ResponseEntity.notFound().build();
    }
    String mime = user.getProfileImageMime() == null
        ? "image/jpeg" : user.getProfileImageMime();
    return ResponseEntity.ok()
        .contentType(MediaType.parseMediaType(mime))
        .cacheControl(CacheControl.noCache())
        .body(user.getProfileImage());
  }

  public record PasswordChange(
      String currentPassword,
      @Size(min = 8) String newPassword
  ) {}

  @PutMapping("/password")
  public Map<String, String> changePassword(
      @AuthenticationPrincipal String principal,
      @Valid @RequestBody PasswordChange request
  ) {
    User user = current(principal);
    if (request.currentPassword() == null
        || !passwords.matches(
            request.currentPassword(), user.getPasswordHash())) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST, "Current password is incorrect");
    }
    if (request.newPassword() == null
        || request.newPassword().length() < 8) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST,
          "New password must contain at least 8 characters");
    }
    user.setPasswordHash(passwords.encode(request.newPassword()));
    users.save(user);
    return Map.of("message", "Password changed successfully");
  }

  @DeleteMapping
  @Transactional
  public ResponseEntity<Void> deleteAccount(
      @AuthenticationPrincipal String principal,
      @RequestBody(required = false) Map<String, String> request
  ) {
    Long userId = Long.valueOf(principal);
    User user = current(principal);
    String confirmation = request == null ? null : request.get("password");
    if (confirmation == null
        || !passwords.matches(confirmation, user.getPasswordHash())) {
      throw new ResponseStatusException(
          HttpStatus.BAD_REQUEST,
          "Enter your current password to delete your account.");
    }

    // Remove dependent records in foreign-key-safe order.
    jdbc.update(
        "UPDATE comments SET parent_comment_id = NULL "
            + "WHERE parent_comment_id IN "
            + "(SELECT id FROM (SELECT id FROM comments WHERE user_id = ?) owned) ",
        userId);
    jdbc.update(
        "DELETE FROM reminders WHERE user_id = ? OR task_id IN "
            + "(SELECT id FROM tasks WHERE user_id = ?)",
        userId, userId);
    jdbc.update(
        "DELETE FROM reading_sessions WHERE user_id = ? OR task_id IN "
            + "(SELECT id FROM tasks WHERE user_id = ?)",
        userId, userId);
    jdbc.update(
        "DELETE FROM collection_items WHERE collection_id IN "
            + "(SELECT id FROM collections WHERE user_id = ?)",
        userId);
    jdbc.update(
        "DELETE FROM vault_members WHERE user_id = ? OR vault_id IN "
            + "(SELECT id FROM vaults WHERE owner_user_id = ?)",
        userId, userId);
    jdbc.update("DELETE FROM comments WHERE user_id = ?", userId);
    jdbc.update("DELETE FROM sync_changes WHERE user_id = ?", userId);
    jdbc.update("DELETE FROM bookmarks WHERE user_id = ?", userId);
    jdbc.update("DELETE FROM notes WHERE user_id = ?", userId);
    jdbc.update("DELETE FROM folders WHERE user_id = ?", userId);
    jdbc.update(
        "DELETE FROM vault_file_content WHERE id IN "
            + "(SELECT id FROM vault_items WHERE user_id = ?)",
        userId);
    jdbc.update("DELETE FROM vault_items WHERE user_id = ?", userId);
    jdbc.update("DELETE FROM collections WHERE user_id = ?", userId);
    jdbc.update("DELETE FROM vaults WHERE owner_user_id = ?", userId);
    jdbc.update("DELETE FROM tasks WHERE user_id = ?", userId);
    jdbc.update("DELETE FROM users WHERE id = ?", userId);

    return ResponseEntity.noContent().build();
  }
}
