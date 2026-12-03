import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

class CommunityPost {
  final String id;
  final String authorId;
  final String authorName;
  final String authorDistrict;
  final String title;
  final String description;
  final String? imageUrl;
  final String category;
  final String? crop;
  final int likesCount;
  final List<String> likedBy;
  final int commentsCount;
  final DateTime timestamp;

  CommunityPost({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorDistrict,
    required this.title,
    required this.description,
    this.imageUrl,
    required this.category,
    this.crop,
    required this.likesCount,
    required this.likedBy,
    required this.commentsCount,
    required this.timestamp,
  });

  factory CommunityPost.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    DateTime postTime = DateTime.now();
    if (data['timestamp'] is Timestamp) {
      postTime = (data['timestamp'] as Timestamp).toDate();
    } else if (data['timestamp'] is String) {
      postTime = DateTime.tryParse(data['timestamp']) ?? DateTime.now();
    }

    return CommunityPost(
      id: doc.id,
      authorId: data['authorId']?.toString() ?? '',
      authorName: data['authorName']?.toString() ?? 'Farmer',
      authorDistrict: data['authorDistrict']?.toString() ?? 'Karnataka',
      title: data['title']?.toString() ?? '',
      description: data['description']?.toString() ?? '',
      imageUrl: data['imageUrl']?.toString(),
      category: data['category']?.toString() ?? 'General Advice',
      crop: data['crop']?.toString(),
      likesCount: (data['likesCount'] as num?)?.toInt() ?? (data['likedBy'] as List?)?.length ?? 0,
      likedBy: List<String>.from(data['likedBy'] ?? []),
      commentsCount: (data['commentsCount'] as num?)?.toInt() ?? 0,
      timestamp: postTime,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'authorId': authorId,
      'authorName': authorName,
      'authorDistrict': authorDistrict,
      'title': title,
      'description': description,
      'imageUrl': imageUrl,
      'category': category,
      'crop': crop,
      'likesCount': likesCount,
      'likedBy': likedBy,
      'commentsCount': commentsCount,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }
}

class PostComment {
  final String id;
  final String authorId;
  final String authorName;
  final String authorDistrict;
  final bool isExpert;
  final String text;
  final DateTime timestamp;

  PostComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorDistrict,
    this.isExpert = false,
    required this.text,
    required this.timestamp,
  });

  factory PostComment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    DateTime cTime = DateTime.now();
    if (data['timestamp'] is Timestamp) {
      cTime = (data['timestamp'] as Timestamp).toDate();
    } else if (data['timestamp'] is String) {
      cTime = DateTime.tryParse(data['timestamp']) ?? DateTime.now();
    }

    return PostComment(
      id: doc.id,
      authorId: data['authorId']?.toString() ?? '',
      authorName: data['authorName']?.toString() ?? 'Farmer',
      authorDistrict: data['authorDistrict']?.toString() ?? 'Karnataka',
      isExpert: data['isExpert'] == true,
      text: data['text']?.toString() ?? '',
      timestamp: cTime,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'authorId': authorId,
      'authorName': authorName,
      'authorDistrict': authorDistrict,
      'isExpert': isExpert,
      'text': text,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }
}

class CommunityService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Stream of community posts with optional category and district filters
  static Stream<List<CommunityPost>> getPostsStream({
    String? category,
    String? district,
  }) {
    Query query = _firestore.collection('community_posts').orderBy('timestamp', descending: true);

    if (category != null && category != 'All') {
      query = query.where('category', isEqualTo: category);
    }
    if (district != null && district != 'All Karnataka') {
      query = query.where('authorDistrict', isEqualTo: district);
    }

    return query.snapshots().map((snapshot) {
      if (snapshot.docs.isEmpty) {
        // Return structured default community posts if collection is currently empty
        return _getDefaultCommunityPosts();
      }
      return snapshot.docs.map((doc) => CommunityPost.fromFirestore(doc)).toList();
    });
  }

  /// Create a new community question or advisory post
  static Future<String?> createPost({
    required String title,
    required String description,
    required String category,
    String? crop,
    required String authorName,
    required String authorDistrict,
    File? imageFile,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final authorId = user?.uid ?? const Uuid().v4();
      final postId = const Uuid().v4();
      String? imageUrl;

      // Upload image to Firebase Storage if provided
      if (imageFile != null && await imageFile.exists()) {
        try {
          final ref = _storage.ref().child('community_photos').child('$postId.jpg');
          final uploadTask = await ref.putFile(
            imageFile,
            SettableMetadata(contentType: 'image/jpeg'),
          );
          imageUrl = await uploadTask.ref.getDownloadURL();
        } catch (e) {
          debugPrint('Storage upload note: $e');
        }
      }

      await _firestore.collection('community_posts').doc(postId).set({
        'authorId': authorId,
        'authorName': authorName,
        'authorDistrict': authorDistrict,
        'title': title.trim(),
        'description': description.trim(),
        'imageUrl': imageUrl,
        'category': category,
        'crop': crop?.trim(),
        'likesCount': 0,
        'likedBy': [],
        'commentsCount': 0,
        'timestamp': FieldValue.serverTimestamp(),
      });

      return postId;
    } catch (e) {
      debugPrint('Error creating community post: $e');
      return null;
    }
  }

  /// Toggle like/upvote on a post
  static Future<void> toggleLike(String postId, String userId) async {
    try {
      final docRef = _firestore.collection('community_posts').doc(postId);
      final doc = await docRef.get();
      if (!doc.exists) return;

      final data = doc.data() ?? {};
      final List likedBy = List.from(data['likedBy'] ?? []);

      if (likedBy.contains(userId)) {
        await docRef.update({
          'likedBy': FieldValue.arrayRemove([userId]),
          'likesCount': FieldValue.increment(-1),
        });
      } else {
        await docRef.update({
          'likedBy': FieldValue.arrayUnion([userId]),
          'likesCount': FieldValue.increment(1),
        });
      }
    } catch (e) {
      debugPrint('Error toggling like: $e');
    }
  }

  /// Add comment to a post
  static Future<void> addComment({
    required String postId,
    required String text,
    required String authorName,
    required String authorDistrict,
    bool isExpert = false,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final authorId = user?.uid ?? const Uuid().v4();
      final commentId = const Uuid().v4();

      final postRef = _firestore.collection('community_posts').doc(postId);

      await postRef.collection('comments').doc(commentId).set({
        'authorId': authorId,
        'authorName': authorName,
        'authorDistrict': authorDistrict,
        'isExpert': isExpert,
        'text': text.trim(),
        'timestamp': FieldValue.serverTimestamp(),
      });

      await postRef.update({
        'commentsCount': FieldValue.increment(1),
      });
    } catch (e) {
      debugPrint('Error adding comment: $e');
    }
  }

  /// Stream of comments for a specific post
  static Stream<List<PostComment>> getCommentsStream(String postId) {
    return _firestore
        .collection('community_posts')
        .doc(postId)
        .collection('comments')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => PostComment.fromFirestore(doc)).toList();
    });
  }

  /// Seed benchmark community posts for instant engagement
  static List<CommunityPost> _getDefaultCommunityPosts() {
    final now = DateTime.now();
    return [
      CommunityPost(
        id: 'seed_post_1',
        authorId: 'expert_1',
        authorName: 'Dr. R. Manjunath (KVK)',
        authorDistrict: 'Kolar',
        title: 'Tomato Leaf Curl Virus Alert after recent heat wave',
        description:
            'Whitefly infestations are triggering leaf curl across Srinivaspur and Mulbagal taluks. Install yellow sticky traps (15-20 per acre) and spray Diafenthiuron 50% WP @ 1g/L of water during evening hours. Avoid spraying during midday.',
        category: 'Disease & Pests',
        crop: 'Tomato',
        likesCount: 28,
        likedBy: [],
        commentsCount: 6,
        timestamp: now.subtract(const Duration(hours: 3)),
      ),
      CommunityPost(
        id: 'seed_post_2',
        authorId: 'farmer_2',
        authorName: 'Suresh Patil',
        authorDistrict: 'Belagavi',
        title: 'Combine Harvester available for rent in Chikkodi taluk',
        description:
            'Kubota combine harvester available for Paddy and Soybean harvesting with experienced driver. Affordable rate ₹1,800/hour. Call or connect via Krushi-Mithra Yard.',
        category: 'Machinery Sharing',
        crop: 'Paddy',
        likesCount: 15,
        likedBy: [],
        commentsCount: 3,
        timestamp: now.subtract(const Duration(hours: 7)),
      ),
      CommunityPost(
        id: 'seed_post_3',
        authorId: 'farmer_3',
        authorName: 'Basavaraj Gowda',
        authorDistrict: 'Mandya',
        title: 'Excellent yield with Ragi GPU-28 variety this Kharif',
        description:
            'Harvested 18 quintals per acre using drip irrigation and Jeevamrutha organic spray every 20 days. Happy to share seeds with local farmers for next season!',
        category: 'Harvest & Buying',
        crop: 'Ragi',
        likesCount: 34,
        likedBy: [],
        commentsCount: 8,
        timestamp: now.subtract(const Duration(hours: 14)),
      ),
      CommunityPost(
        id: 'seed_post_4',
        authorId: 'farmer_4',
        authorName: 'Anand Kumar',
        authorDistrict: 'Shivamogga',
        title: 'Yellow leaf disease management in Arecanut orchards',
        description:
            'Applying Bordeaux mixture (1%) along with Zinc sulphate 50g and Borax 25g per palm during pre-monsoon shows great recovery in Thirthahalli gardens.',
        category: 'General Advice',
        crop: 'Arecanut',
        likesCount: 42,
        likedBy: [],
        commentsCount: 11,
        timestamp: now.subtract(const Duration(days: 1)),
      ),
    ];
  }
}
