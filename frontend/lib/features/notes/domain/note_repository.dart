abstract class NoteRepository {
  Future<List<Map<String, Object?>>> getNotes();
  Future<void> saveNote(String id, String title, String content);
  Future<void> deleteNote(String id);
}
