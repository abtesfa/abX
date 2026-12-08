package com.myvault.files;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Lob;
import jakarta.persistence.Table;

@Entity
@Table(name = "vault_file_content")
public class VaultFileContent {
  @Id
  @Column(length = 36)
  private String id;

  @Lob
  @Column(name = "file_content", nullable = false, columnDefinition = "LONGBLOB")
  private byte[] content;

  protected VaultFileContent() {}

  public VaultFileContent(String id, byte[] content) {
    this.id = id;
    this.content = content;
  }

  public String getId() { return id; }
  public byte[] getContent() { return content; }
}
