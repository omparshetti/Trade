package dev.equitydesk;

import dev.equitydesk.config.AppProperties;
import java.util.LinkedHashMap;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1")
public class HealthController {

    private final JdbcTemplate jdbcTemplate;
    private final AppProperties appProperties;

    public HealthController(JdbcTemplate jdbcTemplate, AppProperties appProperties) {
        this.jdbcTemplate = jdbcTemplate;
        this.appProperties = appProperties;
    }

    @GetMapping("/health")
    public ResponseEntity<Map<String, String>> health() {
        String database = databaseStatus();
        String status = "up".equals(database) ? "up" : "down";
        Map<String, String> body = new LinkedHashMap<>();
        body.put("status", status);
        body.put("database", database);
        body.put("mode", appProperties.getMode());
        if ("up".equals(status)) {
            return ResponseEntity.ok(body);
        }
        return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body(body);
    }

    private String databaseStatus() {
        try {
            Integer one = jdbcTemplate.queryForObject("select 1", Integer.class);
            return one != null && one == 1 ? "up" : "down";
        } catch (RuntimeException ex) {
            return "down";
        }
    }
}
