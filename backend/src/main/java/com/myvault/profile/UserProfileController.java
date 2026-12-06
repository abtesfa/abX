package com.myvault.profile;

import com.myvault.user.User;
import com.myvault.user.UserRepository;
import jakarta.validation.constraints.Size;
import org.springframework.http.*;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import java.io.IOException;
import java.util.Map;

@RestController
@RequestMapping("/api/users/me")
public class UserProfileController {
  private final UserRepository users;
  private final PasswordEncoder passwords;
  public UserProfileController(UserRepository users, PasswordEncoder passwords) {
    this.users = users; this.passwords = passwords;
  }
  private User current(String principal) {
    return users.findById(Long.valueOf(principal)).orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "User not found"));
  }
  @GetMapping public Map<String,Object> profile(@AuthenticationPrincipal String principal) {
    User u = current(principal);
    return Map.of("userId", u.getId(), "fullName", u.getFullName(), "email", u.getEmail(), "hasProfileImage", u.getProfileImage() != null);
  }
  @PostMapping(value="/avatar", consumes=MediaType.MULTIPART_FORM_DATA_VALUE)
  public Map<String,String> uploadAvatar(@AuthenticationPrincipal String principal, @RequestPart("file") MultipartFile file) throws IOException {
    if (file.isEmpty()) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Choose an image first");
    if (file.getSize() > 5 * 1024 * 1024) throw new ResponseStatusException(HttpStatus.PAYLOAD_TOO_LARGE, "Profile image must be 5 MB or smaller");
    String mime = file.getContentType();
    if (mime == null || !mime.matches("image/(jpeg|png|webp)")) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Only JPG, PNG, or WebP images are supported");
    User u = current(principal); u.setProfileImage(file.getBytes()); u.setProfileImageMime(mime); users.save(u);
    return Map.of("message", "Profile photo updated");
  }
  @GetMapping("/avatar") public ResponseEntity<byte[]> avatar(@AuthenticationPrincipal String principal) {
    User u = current(principal);
    if (u.getProfileImage() == null) return ResponseEntity.notFound().build();
    return ResponseEntity.ok().contentType(MediaType.parseMediaType(u.getProfileImageMime() == null ? "image/jpeg" : u.getProfileImageMime())).cacheControl(CacheControl.noCache()).body(u.getProfileImage());
  }
  public record PasswordChange(String currentPassword, @Size(min=8) String newPassword) {}
  @PutMapping("/password") public Map<String,String> changePassword(@AuthenticationPrincipal String principal, @RequestBody PasswordChange request) {
    User u = current(principal);
    if (request.currentPassword() == null || !passwords.matches(request.currentPassword(), u.getPasswordHash())) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Current password is incorrect");
    if (request.newPassword() == null || request.newPassword().length() < 8) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "New password must contain at least 8 characters");
    u.setPasswordHash(passwords.encode(request.newPassword())); users.save(u);
    return Map.of("message", "Password changed successfully");
  }
}
