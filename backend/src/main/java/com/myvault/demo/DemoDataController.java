package com.myvault.demo;

import java.util.Map;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/demo")
public class DemoDataController {
  private final DemoDataService demoData;

  public DemoDataController(DemoDataService demoData) {
    this.demoData = demoData;
  }

  @PostMapping("/seed")
  public Map<String, Integer> seed(Authentication authentication) {
    return demoData.seedIfEmpty(Long.valueOf(authentication.getName()));
  }
}
