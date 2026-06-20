import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../shared/models/paginated.dart';
import 'album_models.dart';

class AlbumsRepository {
  AlbumsRepository(this._client);
  final DioClient _client;
  Dio get _dio => _client.dio;

  Future<Paginated<AlbumListItem>> fetchList({String? category, int page = 1, int pageSize = 20}) async {
    final resp = await _dio.get<dynamic>('/v1/albums/', queryParameters: {
      if (category != null && category.isNotEmpty) 'category': category,
      'page': page, 'page_size': pageSize,
    });
    return Paginated.fromAny(resp.data, AlbumListItem.fromJson);
  }

  Future<AlbumDetail> createAlbum(String title, String description, String category, {int? activity}) async {
    final resp = await _dio.post<Map<String, dynamic>>('/v1/albums/', data: {
      'title': title, 'description': description, 'category': category, 'activity': activity,
    });
    return AlbumDetail.fromJson(resp.data!);
  }

  Future<AlbumDetail> fetchDetail(int id) async {
    final resp = await _dio.get<Map<String, dynamic>>('/v1/albums/$id/');
    return AlbumDetail.fromJson(resp.data!);
  }

  Future<void> deleteAlbum(int id) => _dio.delete<dynamic>('/v1/albums/$id/');

  Future<PhotoDetail> uploadPhoto(int albumId, String imagePath, String caption, String displayMode) async {
    final form = FormData.fromMap({'caption': caption, 'display_mode': displayMode});
    form.files.add(MapEntry('image', await MultipartFile.fromFile(imagePath, filename: imagePath.split('/').last)));
    final resp = await _dio.post<Map<String, dynamic>>('/v1/albums/$albumId/photos/',
        data: form, options: Options(sendTimeout: const Duration(seconds: 120)));
    return PhotoDetail.fromJson(resp.data!);
  }

  Future<PhotoDetail> fetchPhotoDetail(int id) async {
    final resp = await _dio.get<Map<String, dynamic>>('/v1/photos/$id/');
    return PhotoDetail.fromJson(resp.data!);
  }

  Future<void> deletePhoto(int id) => _dio.delete<dynamic>('/v1/photos/$id/delete/');

  Future<void> createPhotoComment(int photoId, String content, String displayMode) async {
    await _dio.post<dynamic>('/v1/photos/$photoId/comments/', data: {'content': content, 'display_mode': displayMode});
  }

  Future<void> replyToPhotoComment(int commentId, String content, String displayMode) async {
    await _dio.post<dynamic>('/v1/photo-comments/$commentId/replies/', data: {'content': content, 'display_mode': displayMode});
  }

  Future<void> deletePhotoComment(int commentId) => _dio.delete<dynamic>('/v1/photo-comments/$commentId/');
}
