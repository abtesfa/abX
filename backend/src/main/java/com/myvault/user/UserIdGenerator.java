
package com.myvault.user;

import java.sql.Statement;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.jdbc.support.KeyHolder;
import org.springframework.stereotype.Component;

@Component
public class UserIdGenerator {

    private final JdbcTemplate jdbcTemplate;

    public UserIdGenerator(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public Long generate() {
        KeyHolder keyHolder = new GeneratedKeyHolder();

        jdbcTemplate.update(
            connection -> connection.prepareStatement(
                "INSERT INTO user_id_allocator (id) VALUES (NULL)",
                Statement.RETURN_GENERATED_KEYS
            ),
            keyHolder
        );

        Number key = keyHolder.getKey();

        if (key == null) {
            throw new IllegalStateException(
                "TiDB did not return a generated user ID"
            );
        }

        return key.longValue();
    }
}
