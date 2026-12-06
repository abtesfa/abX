package com.myvault.auth;
import com.myvault.user.*;
import com.myvault.config.JwtTokenService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import org.springframework.http.*;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;
import java.util.Map;
@RestController @RequestMapping("/api/auth")
public class AuthController {
 private final UserRepository users; private final PasswordEncoder encoder; private final JwtTokenService tokens;
 public AuthController(UserRepository users, PasswordEncoder encoder, JwtTokenService tokens){this.users=users;this.encoder=encoder;this.tokens=tokens;}
 public record Signup(@NotBlank String fullName,@Email @NotBlank String email,@NotBlank @Size(min=8) String password){}
 public record Login(@Email @NotBlank String email,@NotBlank String password){}
 @PostMapping("/signup") public ResponseEntity<?> signup(@Valid @RequestBody Signup r){
   if(users.findByEmail(r.email().toLowerCase()).isPresent()) return ResponseEntity.status(409).body(Map.of("message","Email already registered"));
   User u=new User(); u.setFullName(r.fullName()); u.setEmail(r.email().toLowerCase()); u.setPasswordHash(encoder.encode(r.password())); users.save(u);
   return ResponseEntity.status(201).body(Map.of("message","Account created","userId",u.getId(),"fullName",u.getFullName(),"email",u.getEmail(),"accessToken",tokens.issue(u.getId())));
 }
 @PostMapping("/login") public ResponseEntity<?> login(@Valid @RequestBody Login r){
   var u=users.findByEmail(r.email().toLowerCase());
   if(u.isEmpty() || !encoder.matches(r.password(),u.get().getPasswordHash())) return ResponseEntity.status(401).body(Map.of("message","Invalid email or password"));
   return ResponseEntity.ok(Map.of("message","Credentials verified","userId",u.get().getId(),"fullName",u.get().getFullName(),"email",u.get().getEmail(),"accessToken",tokens.issue(u.get().getId())));
 }
 @PostMapping("/forgot-password") public ResponseEntity<?> forgot(@RequestBody Map<String,String> r){
   // Production: generate single-use expiring token and send email through a configured provider.
   return ResponseEntity.accepted().body(Map.of("message","If the account exists, password reset instructions will be sent."));
 }
}
