package com.myvault.notes;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
public interface NoteRepository extends JpaRepository<Note,String> {
 List<Note> findByUserIdAndDeletedFalseOrderByUpdatedAtDesc(Long userId);
 List<Note> findByUserIdOrderByUpdatedAtDesc(Long userId);
}
