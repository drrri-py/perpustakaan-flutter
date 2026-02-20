import 'package:cloud_firestore/cloud_firestore.dart';

class Book {
  final String id;
  final String title;
  final String author;
  final String summary;
  final int year;
  final String genre;
  final DateTime createdAt;
  final DateTime updatedAt;

  Book({
    required this.id,
    required this.title,
    required this.author,
    required this.summary,
    required this.year,
    required this.genre,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Book.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return Book(
      id: doc.id,
      title: data['title'] ?? '',
      author: data['author'] ?? '',
      summary: data['summary'] ?? '',
      year: data['year'] ?? 0,
      genre: data['genre'] ?? '',
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'author': author,
      'summary': summary,
      'year': year,
      'genre': genre,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

class BooksApi {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Future<List<Book>> fetchBooks(
    int pageSize,
    int offset, {
    String? author,
  }) async {
    try {
      Query query = _db.collection('books');

      if (author != null && author.isNotEmpty) {
        // Implement simple prefix search for author
        query = query
            .where('author', isGreaterThanOrEqualTo: author)
            .where('author', isLessThan: author + 'z');
      }

      query = query.orderBy('createdAt', descending: true);
      
      // Note: Full pagination with Firestore requires StartAfterDocument.
      // For simplicity with offset, we use limit.
      query = query.limit(pageSize + offset);

      final querySnapshot = await query.get();
      
      // Skip the offset to simulate SQL offset behavior naively,
      // though optimal Firestore pagination uses DocumentSnapshots.
      final docs = querySnapshot.docs.skip(offset).toList();

      return docs.map((doc) => Book.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to fetch books from Firestore: $e');
    }
  }

  static Future<Book> fetchBookDetails(String bookId) async {
    try {
      final doc = await _db.collection('books').doc(bookId).get();
      if (!doc.exists) throw Exception('Book not found');
      return Book.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to fetch book details: $e');
    }
  }

  static Future<void> updateBook(
      String bookId, Map<String, dynamic> updatedData) async {
    try {
      updatedData['updatedAt'] = FieldValue.serverTimestamp();
      await _db.collection('books').doc(bookId).update(updatedData);
    } catch (e) {
      throw Exception('Failed to update book: $e');
    }
  }

  static Future<void> createBook(Map<String, dynamic> bookData) async {
    try {
      bookData['createdAt'] = FieldValue.serverTimestamp();
      bookData['updatedAt'] = FieldValue.serverTimestamp();
      await _db.collection('books').add(bookData);
    } catch (e) {
      throw Exception('Failed to create book: $e');
    }
  }

  static Future<void> deleteBook(String bookId) async {
    try {
      await _db.collection('books').doc(bookId).delete();
    } catch (e) {
      throw Exception('Failed to delete book: $e');
    }
  }
}
