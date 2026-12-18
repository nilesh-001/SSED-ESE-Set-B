package edu.lab.food;
import java.util.*;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.core.JsonProcessingException;
import org.springframework.jdbc.core.JdbcTemplate;
import java.util.concurrent.CopyOnWriteArrayList;
import org.springframework.web.bind.annotation.*;
@RestController
@RequestMapping("/api")

public class MenuController {
  private final JdbcTemplate db;
  private final ObjectMapper json;

  public MenuController(JdbcTemplate db, ObjectMapper json) {
    this.db = db;
    this.json = json;
  }

  private final List<Map<String,Object>> menu = new CopyOnWriteArrayList<>(List.of(
    Map.of("id",1,"name","Margherita Pizza","price",249),
    Map.of("id",2,"name","Veg Burger","price",129),
    Map.of("id",3,"name","Pasta Alfredo","price",199)));
  @GetMapping("/menu") public List<Map<String,Object>> menu() { return menu; }
  @PostMapping("/orders") public Map<String,Object> order(@RequestBody Map<String,Object> body) throws JsonProcessingException {
    String id = "FOOD-" + UUID.randomUUID();
    Object items = body.getOrDefault("items", List.of());
    db.update("INSERT INTO demo_orders(id, items) VALUES (?, ?)", id, json.writeValueAsString(items));
    return Map.of("message", "Demo order received", "orderId", id, "items", items);
  }
  @GetMapping("/health") public Map<String,String> health() { return Map.of("status","ok"); }
}

@RestController
class HealthController {
  @GetMapping("/health") public Map<String,String> health() { return Map.of("status","ok"); }
}
