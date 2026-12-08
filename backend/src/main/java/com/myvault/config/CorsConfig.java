package com.myvault.config;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.cors.*;
import org.springframework.web.filter.CorsFilter;
import java.util.List;
@Configuration
public class CorsConfig {
 @Bean CorsFilter corsFilter() {
   CorsConfiguration c = new CorsConfiguration();
   c.setAllowedOriginPatterns(List.of("*"));
   c.setAllowedMethods(List.of("GET","POST","PUT","PATCH","DELETE","OPTIONS"));
   c.setAllowedHeaders(List.of("*"));
   c.setAllowCredentials(false);
   UrlBasedCorsConfigurationSource s = new UrlBasedCorsConfigurationSource();
   s.registerCorsConfiguration("/**", c);
   return new CorsFilter(s);
 }
}
