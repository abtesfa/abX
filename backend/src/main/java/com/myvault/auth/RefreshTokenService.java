
package com.myvault.auth;

import java.security.MessageDigest;
import java.security.SecureRandom;
import java.sql.Timestamp;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import java.util.UUID;

import org.springframework.dao.EmptyResultDataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class RefreshTokenService {

    private static final Duration TOKEN_LIFETIME =
            Duration.ofDays(30);

    private static final SecureRandom RANDOM = new SecureRandom();

    private final JdbcTemplate jdbc;

    public RefreshTokenService(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public record IssuedToken(
            String token,
            Instant expiresAt
    ) {}

    private record StoredToken(
            String familyId,
            Long userId,
            Instant expiresAt,
            Instant revokedAt,
            String replacedByHash
    ) {}

    @Transactional
    public IssuedToken issue(Long userId) {
        String rawToken = generateToken();
        String hash = hash(rawToken);
        String familyId = UUID.randomUUID().toString();

        Instant expiresAt = Instant.now().plus(TOKEN_LIFETIME);

        jdbc.update(
            """
            INSERT INTO refresh_tokens
                (token_hash, family_id, user_id, expires_at)
            VALUES (?, ?, ?, ?)
            """,
            hash,
            familyId,
            userId,
            Timestamp.from(expiresAt)
        );

        return new IssuedToken(rawToken, expiresAt);
    }

    @Transactional
    public IssuedToken rotate(String rawToken) {
        if (rawToken == null || rawToken.isBlank()) {
            return null;
        }

        String oldHash = hash(rawToken);

        StoredToken stored;

        try {
            stored = jdbc.queryForObject(
                """
                SELECT family_id, user_id, expires_at,
                       revoked_at, replaced_by_hash
                FROM refresh_tokens
                WHERE token_hash = ?
                FOR UPDATE
                """,
                (rs, rowNum) -> new StoredToken(
                    rs.getString("family_id"),
                    rs.getLong("user_id"),
                    rs.getTimestamp("expires_at").toInstant(),
                    rs.getTimestamp("revoked_at") == null
                        ? null
                        : rs.getTimestamp("revoked_at").toInstant(),
                    rs.getString("replaced_by_hash")
                ),
                oldHash
            );
        } catch (EmptyResultDataAccessException exception) {
            return null;
        }

        if (stored.revokedAt() != null) {
            // A previously rotated token was reused.
            // Revoke its entire token family.
            if (stored.replacedByHash() != null) {
                jdbc.update(
                    """
                    UPDATE refresh_tokens
                    SET revoked_at = COALESCE(
                        revoked_at, CURRENT_TIMESTAMP(6)
                    )
                    WHERE family_id = ?
                    """,
                    stored.familyId()
                );
            }

            return null;
        }

        if (!stored.expiresAt().isAfter(Instant.now())) {
            jdbc.update(
                """
                UPDATE refresh_tokens
                SET revoked_at = CURRENT_TIMESTAMP(6)
                WHERE token_hash = ?
                """,
                oldHash
            );

            return null;
        }

        String newRawToken = generateToken();
        String newHash = hash(newRawToken);

        Instant now = Instant.now();
        Instant newExpiry = now.plus(TOKEN_LIFETIME);

        jdbc.update(
            """
            UPDATE refresh_tokens
            SET revoked_at = ?, replaced_by_hash = ?
            WHERE token_hash = ? AND revoked_at IS NULL
            """,
            Timestamp.from(now),
            newHash,
            oldHash
        );

        jdbc.update(
            """
            INSERT INTO refresh_tokens
                (token_hash, family_id, user_id, expires_at)
            VALUES (?, ?, ?, ?)
            """,
            newHash,
            stored.familyId(),
            stored.userId(),
            Timestamp.from(newExpiry)
        );

        return new IssuedToken(newRawToken, newExpiry);
    }
  
public Long findUserId(String rawToken) {
    if (rawToken == null || rawToken.isBlank()) {
        return null;
    }

    try {
        return jdbc.queryForObject(
            "SELECT user_id FROM refresh_tokens WHERE token_hash = ?",
            Long.class,
            hash(rawToken)
        );
    } catch (EmptyResultDataAccessException exception) {
        return null;
    }
}

    @Transactional
    public void revoke(String rawToken) {
        if (rawToken == null || rawToken.isBlank()) {
            return;
        }

        jdbc.update(
            """
            UPDATE refresh_tokens
            SET revoked_at = CURRENT_TIMESTAMP(6)
            WHERE token_hash = ? AND revoked_at IS NULL
            """,
            hash(rawToken)
        );
    }

    private String generateToken() {
        byte[] bytes = new byte[32];
        RANDOM.nextBytes(bytes);

        return Base64.getUrlEncoder()
                .withoutPadding()
                .encodeToString(bytes);
    }

    private String hash(String token) {
        try {
            MessageDigest digest =
                    MessageDigest.getInstance("SHA-256");

            byte[] result = digest.digest(
                    token.getBytes(java.nio.charset.StandardCharsets.UTF_8)
            );

            return HexFormat.of().formatHex(result);

        } catch (Exception exception) {
            throw new IllegalStateException(
                    "Unable to hash refresh token", exception
            );
        }
    }
}
