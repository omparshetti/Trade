package dev.equitydesk.config;

import jakarta.annotation.PostConstruct;
import java.util.Set;
import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "app")
public class AppProperties {

    private static final Set<String> MODES = Set.of("demo", "historical", "live");

    private String mode = "demo";

    @PostConstruct
    void validate() {
        if (!MODES.contains(mode)) {
            throw new IllegalStateException("APP_MODE must be demo, historical, or live");
        }
    }

    public String getMode() {
        return mode;
    }

    public void setMode(String mode) {
        this.mode = mode;
    }
}
