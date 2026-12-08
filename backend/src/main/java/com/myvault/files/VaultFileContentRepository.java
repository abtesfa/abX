package com.myvault.files;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface VaultFileContentRepository extends JpaRepository<VaultFileContent, String> {
  @Query("select content.id from VaultFileContent content where content.id in :ids")
  List<String> findExistingIds(@Param("ids") List<String> ids);
}
