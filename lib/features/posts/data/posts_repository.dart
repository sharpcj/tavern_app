import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../shared/models/paginated.dart';
import 'post_models.dart';

/// 动态发布/编辑请求数据（multipart）。
class PostCreatePayload {
  PostCreatePayload({
    required this.content,
    required this.category,
    required this.displayMode,
    this.imagePaths = const [],
  });

  final String content;
  final String category;
  final String displayMode; // real_name / nickname
  final List<String> imagePaths; // 本地图片文件路径
}

/// 评论/回复请求数据。
class CommentCreatePayload {
  CommentCreatePayload({required this.content, required this.displayMode});
  final String content;
  final String displayMode;

  Map<String, dynamic> toJson() => {'content': content, 'display_mode': displayMode};
}

/// 动态与评论接口仓库。
class PostsRepository {
  PostsRepository(this._client);
  final DioClient _client;
  Dio get _dio => _client.dio;

  /// 动态列表：GET /v1/posts/。
  Future<Paginated<PostListItem>> fetchPosts({
    String? category,
    int page = 1,
    int pageSize = 20,
  }) async {
    final resp = await _dio.get<dynamic>('/v1/posts/', queryParameters: {
      if (category != null && category.isNotEmpty) 'category': category,
      'page': page,
      'page_size': pageSize,
    });
    return Paginated.fromAny(resp.data, PostListItem.fromJson);
  }

  /// 动态详情：GET /v1/posts/{id}/。
  Future<PostDetail> fetchDetail(int id) async {
    final resp = await _dio.get<Map<String, dynamic>>('/v1/posts/$id/');
    return PostDetail.fromJson(resp.data!);
  }

  /// 发布动态：POST /v1/posts/（multipart）。
  Future<PostDetail> createPost(PostCreatePayload payload) async {
    final form = await _buildFormData(payload);
    final resp = await _dio.post<Map<String, dynamic>>(
      '/v1/posts/',
      data: form,
      options: Options(sendTimeout: const Duration(seconds: 60), receiveTimeout: const Duration(seconds: 60)),
    );
    return PostDetail.fromJson(resp.data!);
  }

  /// 编辑动态：PATCH /v1/posts/{id}/（Web 仅改 content）。
  Future<PostDetail> updatePostContent(int id, String content) async {
    final form = FormData.fromMap({'content': content});
    final resp = await _dio.patch<Map<String, dynamic>>('/v1/posts/$id/', data: form);
    return PostDetail.fromJson(resp.data!);
  }

  /// 删除动态：DELETE /v1/posts/{id}/。
  Future<void> deletePost(int id) async {
    await _dio.delete<dynamic>('/v1/posts/$id/');
  }

  /// 评论列表：GET /v1/posts/{id}/comments/（取 results）。
  Future<List<CommentItem>> fetchComments(int postId) async {
    final resp = await _dio.get<dynamic>('/v1/posts/$postId/comments/');
    return Paginated.fromAny(resp.data, CommentItem.fromJson).results;
  }

  /// 发评论：POST /v1/posts/{id}/comments/。
  Future<void> createComment(int postId, CommentCreatePayload payload) async {
    await _dio.post<dynamic>('/v1/posts/$postId/comments/', data: payload.toJson());
  }

  /// 回复评论：POST /v1/comments/{commentId}/replies/。
  Future<void> replyToComment(int commentId, CommentCreatePayload payload) async {
    await _dio.post<dynamic>('/v1/comments/$commentId/replies/', data: payload.toJson());
  }

  /// 删除评论/回复：DELETE /v1/comments/{commentId}/。
  Future<void> deleteComment(int commentId) async {
    await _dio.delete<dynamic>('/v1/comments/$commentId/');
  }

  Future<FormData> _buildFormData(PostCreatePayload p) async {
    final map = <String, dynamic>{
      'content': p.content,
      'category': p.category,
      'display_mode': p.displayMode,
    };
    final form = FormData.fromMap(map);
    for (final path in p.imagePaths) {
      form.files.add(MapEntry(
        'uploaded_images',
        await MultipartFile.fromFile(path, filename: path.split('/').last),
      ));
    }
    return form;
  }
}
