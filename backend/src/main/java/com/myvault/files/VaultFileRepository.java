package com.myvault.files;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
public interface VaultFileRepository extends JpaRepository<VaultFile,String> {
 List<VaultFile> findByUserIdAndDeletedFalse(Long userId);
 List<VaultFile> findByUserIdOrderByUpdatedAtDesc(Long userId);
}
