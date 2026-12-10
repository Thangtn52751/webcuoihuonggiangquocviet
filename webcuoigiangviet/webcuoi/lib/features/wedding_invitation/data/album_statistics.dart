/// Ranks photo indexes by descending likes, preserving album order for ties.
List<int> rankAlbumPhotos(List<String> imagePaths, Map<String, int> likes) {
  final indexes = List<int>.generate(imagePaths.length, (index) => index);
  indexes.sort((first, second) {
    final byLikes = (likes[imagePaths[second]] ?? 0).compareTo(
      likes[imagePaths[first]] ?? 0,
    );
    return byLikes == 0 ? first.compareTo(second) : byLikes;
  });
  return indexes;
}
