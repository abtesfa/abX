import '../domain/note_repository.dart';
import 'note_local_data_source.dart';

class NoteRepositoryImpl implements NoteRepository {
  NoteRepositoryImpl(this.local);
  final NoteLocalDataSource local;
  @override
  Future<List<Map<String, Object?>>> getNotes() => local.all();
  @override
  Future<void> saveNote(String id, String title, String content) =>
      local.save(id: id, title: title, content: content);
  @override
  Future<void> deleteNote(String id) => local.softDelete(id);
}
