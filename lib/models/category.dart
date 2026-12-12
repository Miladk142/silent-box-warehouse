class Category {
  final int? id;
  final String name;
  final String icon;
  final String color;

  Category({this.id, required this.name, required this.icon, required this.color});

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'icon': icon, 'color': color};
  factory Category.fromMap(Map<String, dynamic> map) => Category(
    id: map['id'], name: map['name'], icon: map['icon'], color: map['color']);

  static List<Category> defaultCategories() => [
    Category(id: 1, name: 'کلید مینیاتوری و برق', icon: 'electric_bolt', color: '#FFC107'),
    Category(id: 2, name: 'فیوز و کنتاکتور', icon: 'electrical_services', color: '#F44336'),
    Category(id: 3, name: 'سیم و کابل', icon: 'cable', color: '#795548'),
    Category(id: 4, name: 'ترمینال و اتصالات', icon: 'settings_input_component', color: '#607D8B'),
    Category(id: 5, name: 'ریل و تجهیزات برق', icon: 'view_column', color: '#9E9E9E'),
    Category(id: 6, name: 'فن و تهویه', icon: 'air', color: '#03A9F4'),
    Category(id: 7, name: 'توری و فیلتر فن', icon: 'grid_on', color: '#00BCD4'),
    Category(id: 8, name: 'پمپ آب', icon: 'water_drop', color: '#2196F3'),
    Category(id: 9, name: 'شیلنگ و اتصالات آب', icon: 'plumbing', color: '#009688'),
    Category(id: 10, name: 'شیر برقی', icon: 'toggle_on', color: '#3F51B5'),
    Category(id: 11, name: 'فیلتر و مخزن آب', icon: 'filter_alt', color: '#4CAF50'),
    Category(id: 12, name: 'بدنه و شاسی', icon: 'view_in_ar', color: '#455A64'),
    Category(id: 13, name: 'عایق صوتی', icon: 'volume_off', color: '#673AB7'),
    Category(id: 14, name: 'پیچ و مهره', icon: 'hardware', color: '#9C27B0'),
    Category(id: 15, name: 'لرزه‌گیر', icon: 'waves', color: '#E91E63'),
    Category(id: 16, name: 'سایر قطعات', icon: 'category', color: '#FF5722'),
  ];
}
