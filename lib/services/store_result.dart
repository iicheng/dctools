/// 本地存储读取结果：区分「没有数据」和「数据损坏」。
///
/// 损坏时 [corrupted] 为 true，原始文本已另存到隔离区（quarantine），
/// 上层应提示用户，而不是把空列表当成真实数据继续覆盖保存。
class StoreLoadResult<T> {
  const StoreLoadResult({required this.items, this.corrupted = false});

  final List<T> items;
  final bool corrupted;
}
