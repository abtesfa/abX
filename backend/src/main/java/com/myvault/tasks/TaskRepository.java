package com.myvault.tasks;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
public interface TaskRepository extends JpaRepository<Task,String> {
  List<Task> findByUserIdAndDeletedFalseOrderByDueAtAsc(Long userId);
  List<Task> findByUserIdOrderByDueAtAsc(Long userId);
}
