/// Which part of a long list to load.
class PageRequest {
  const PageRequest({this.limit = 50, this.offset = 0})
    : assert(limit > 0 && offset >= 0, 'Invalid page');

  final int limit;
  final int offset;

  PageRequest get next => PageRequest(limit: limit, offset: offset + limit);
}
