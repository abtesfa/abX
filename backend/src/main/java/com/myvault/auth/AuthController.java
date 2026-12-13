
package com.myvault.auth;

import com.myvault.config.JwtTokenService;
import com.myvault.user.User;
import com.myvault.user.UserRepository;
import com.myvault.user.UserIdGenerator;

import jakarta.persistence.EntityManager;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.util.Map;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final UserRepository users;
    private final PasswordEncoder encoder;
    private final JwtTokenService tokens;
    private final PasswordResetService passwordReset;
    private final UserIdGenerator userIdGenerator;
    private final EntityManager entityManager;

    public AuthController(
            UserRepository users,
            PasswordEncoder encoder,
            JwtTokenService tokens,
            PasswordResetService passwordReset,
            UserIdGenerator userIdGenerator,
            EntityManager entityManager
    ) {
        this.users = users;
        this.encoder = encoder;
        this.tokens = tokens;
        this.passwordReset = passwordReset;
        this.userIdGenerator = userIdGenerator;
        this.entityManager = entityManager;
    }

    public record Signup(
            @NotBlank @Size(max = 160) String fullName,
            @Email @NotBlank @Size(max = 190) String email,
            @NotBlank @Size(min = 8) String password
    ) {}

    public record Login(
            @Email @NotBlank String email,
            @NotBlank String password
    ) {}

    public record ForgotPassword(
            @Email @NotBlank String email
    ) {}

    public record ResetPassword(
            @Email @NotBlank String email,
            @NotBlank String code,
            @NotBlank @Size(min = 8) String newPassword
    ) {}

    @Transactional
    @PostMapping("/signup")
    public ResponseEntity<?> signup(
            @Valid @RequestBody Signup request
    ) {

        String email = request.email().trim().toLowerCase();

        if (users.findByEmail(email).isPresent()) {
            return ResponseEntity.status(HttpStatus.CONFLICT)
                    .body(Map.of("message", "Email already registered"));
        }

        User user = new User();

        user.setId(userIdGenerator.generate());
        user.setFullName(request.fullName().trim());
        user.setEmail(email);
        user.setPasswordHash(encoder.encode(request.password()));

        entityManager.persist(user);
        entityManager.flush();

        return ResponseEntity.status(HttpStatus.CREATED).body(Map.of(
                "message", "Account created",
                "userId", user.getId(),
                "fullName", user.getFullName(),
                "email", user.getEmail(),
                "accessToken", tokens.issue(user.getId())
        ));
    }

    @PostMapping("/login")
    public ResponseEntity<?> login(
            @Valid @RequestBody Login request
    ) {

        var user = users.findByEmail(
                request.email().trim().toLowerCase()
        );

        if (user.isEmpty()
                || !encoder.matches(
                        request.password(),
                        user.get().getPasswordHash()
                )) {

            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Invalid email or password"));
        }

        User account = user.get();

        return ResponseEntity.ok(Map.of(
                "message", "Credentials verified",
                "userId", account.getId(),
                "fullName", account.getFullName(),
                "email", account.getEmail(),
                "accessToken", tokens.issue(account.getId())
        ));
    }

    @PostMapping("/forgot-password")
    public ResponseEntity<?> forgotPassword(
            @Valid @RequestBody ForgotPassword request
    ) {

        passwordReset.requestCode(request.email());

        return ResponseEntity.accepted().body(Map.of(
                "message",
                "If an account exists for that email, a reset code has been sent."
        ));
    }

    @PostMapping("/reset-password")
    public ResponseEntity<?> resetPassword(
            @Valid @RequestBody ResetPassword request
    ) {

        passwordReset.resetPassword(
                request.email(),
                request.code(),
                request.newPassword()
        );

        return ResponseEntity.ok(Map.of(
                "message",
                "Password reset successfully. You can now sign in."
        ));
    }
}
