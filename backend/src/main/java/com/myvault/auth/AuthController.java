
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
    private final RefreshTokenService refreshTokens;
    private final PasswordResetService passwordReset;
    private final UserIdGenerator userIdGenerator;
    private final EntityManager entityManager;

    public AuthController(
            UserRepository users,
            PasswordEncoder encoder,
            JwtTokenService tokens,
            RefreshTokenService refreshTokens,
            PasswordResetService passwordReset,
            UserIdGenerator userIdGenerator,
            EntityManager entityManager
    ) {
        this.users = users;
        this.encoder = encoder;
        this.tokens = tokens;
        this.refreshTokens = refreshTokens;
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

    public record Refresh(
            @NotBlank String refreshToken
    ) {}

    public record ForgotPassword(
            @Email @NotBlank String email
    ) {}

    public record ResetPassword(
            @Email @NotBlank String email,
            @NotBlank String code,
            @NotBlank @Size(min = 8) String newPassword
    ) {}

    private Map<String, Object> createSession(
            User user,
            String message
    ) {
        RefreshTokenService.IssuedToken refresh =
                refreshTokens.issue(user.getId());

        return Map.of(
                "message", message,
                "userId", user.getId(),
                "fullName", user.getFullName(),
                "email", user.getEmail(),
                "accessToken", tokens.issue(user.getId()),
                "refreshToken", refresh.token(),
                "refreshTokenExpiresAt", refresh.expiresAt().toString()
        );
    }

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

        return ResponseEntity.status(HttpStatus.CREATED)
                .body(createSession(user, "Account created"));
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

        return ResponseEntity.ok(
                createSession(user.get(), "Credentials verified")
        );
    }

    @PostMapping("/refresh")
    public ResponseEntity<?> refresh(
            @Valid @RequestBody Refresh request
    ) {

        RefreshTokenService.IssuedToken refreshed =
                refreshTokens.rotate(request.refreshToken());

        if (refreshed == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Refresh token expired or invalid"));
        }

        Long userId = getUserId(request.refreshToken(), refreshed);

        return ResponseEntity.ok(Map.of(
                "accessToken", tokens.issue(userId),
                "refreshToken", refreshed.token(),
                "refreshTokenExpiresAt", refreshed.expiresAt().toString()
        ));
    }

    private Long getUserId(
            String oldRefreshToken,
            RefreshTokenService.IssuedToken refreshed
    ) {
        // The replacement token belongs to the same user.
        // Retrieve the user ID from the newly stored token.
        return refreshTokens.findUserId(refreshed.token());
    }

    @PostMapping("/logout")
    public ResponseEntity<?> logout(
            @Valid @RequestBody Refresh request
    ) {

        refreshTokens.revoke(request.refreshToken());

        return ResponseEntity.ok(Map.of(
                "message", "Logged out successfully"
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
