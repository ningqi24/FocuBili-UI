import 'package:flutter/material.dart';

/// 一个可供用户重命名、隐藏或停用的设置分组。
///
/// 分组是独立实体：卡片通过 [DashboardLayout.cardSection] 归属到某个分组，
/// 因此移动卡片只改变顺序，不会把标题一起带走。
class DashboardSection {
  /// 创建分组定义；[enabled] 为 false 时仍显示卡片，只是不画标题。
  const DashboardSection({
    required this.id,
    required this.title,
    this.enabled = true,
    this.hidden = false,
    this.collapsible = false,
  });

  /// 稳定身份，来自首次登记时的分组标题，之后不随重命名改变。
  final String id;

  /// 用户可修改的显示标题。
  final String title;

  /// 是否绘制标题；关闭后本组卡片连成一片，但内容仍在。
  final bool enabled;

  /// 是否整组收起；开启后本组卡片不渲染。
  final bool hidden;

  /// 是否允许用户隐藏整组（必需分组传 false）。
  final bool collapsible;

  /// 替换指定字段，未传入的保持原值。
  DashboardSection copyWith({
    String? title,
    bool? enabled,
    bool? hidden,
    bool? collapsible,
  }) => DashboardSection(
    id: id,
    title: title ?? this.title,
    enabled: enabled ?? this.enabled,
    hidden: hidden ?? this.hidden,
    collapsible: collapsible ?? this.collapsible,
  );

  /// 保存到本机 JSON；只写用户可改的字段，其余由登记表还原。
  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'title': title,
    'enabled': enabled,
    'hidden': hidden,
  };

  /// 从已解码 JSON 安全读取；缺少编号或标题时返回 null。
  static DashboardSection? tryParse(Object? value) {
    if (value is! Map) return null;
    final Object? id = value['id'];
    final Object? title = value['title'];
    if (id is! String || id.trim().isEmpty) return null;
    if (title is! String || title.trim().isEmpty) return null;
    return DashboardSection(
      id: id.trim(),
      title: title.trim(),
      enabled: value['enabled'] != false,
      hidden: value['hidden'] == true,
    );
  }

  /// 判断两个分组除可变字段外是否为同一定义。
  @override
  bool operator ==(Object other) =>
      other is DashboardSection &&
      id == other.id &&
      title == other.title &&
      enabled == other.enabled &&
      hidden == other.hidden &&
      collapsible == other.collapsible;

  @override
  int get hashCode => Object.hash(id, title, enabled, hidden, collapsible);
}

/// 页面登记的卡片，身份永远使用稳定编号而非标题或下标。
class DashboardCardDefinition {
  /// 登记卡片及其当前可用性；必需卡片允许移动但不能隐藏。
  const DashboardCardDefinition({
    required this.id,
    required this.title,
    required this.icon,
    required this.builder,
    this.editingBuilder,
    this.required = false,
    this.available = true,
    this.fullWidth = false,
    this.defaultHidden = false,
    this.sectionTitle,
  });
  final String id;
  final String title;
  final IconData icon;
  final WidgetBuilder builder;

  /// 可选的受限编辑内容，仅此构建器自行开放安全的个性化操作。
  final WidgetBuilder? editingBuilder;
  final bool required;
  final bool available;
  final bool fullWidth;

  /// 首次登记时默认隐藏；用户主动开启后不再回到隐藏集合。
  final bool defaultHidden;

  /// 卡片所属分组标题；连续且相同的分组只在其第一张卡片上方渲染一次，
  /// 由 [EditableCardBoard] 作为独立整行绘制，与卡片本身分离。
  final String? sectionTitle;
}

/// 完整布局保留暂不可用以及新旧版本未知的编号。
///
/// 分组是独立实体：卡片通过 [cardSection] 归属，[order] 只表达全局顺序。
/// 移动卡片不会改变归属，因此标题不会跟着卡片跑。
class DashboardLayout {
  /// 创建不可变布局快照；分组参数全部可选，旧调用方无需改动。
  DashboardLayout({
    required Iterable<String> order,
    Iterable<String> hidden = const [],
    Iterable<DashboardSection> sections = const [],
    Map<String, String> cardSection = const {},
  }) : order = List.unmodifiable(order),
       hidden = Set.unmodifiable(hidden),
       sections = List.unmodifiable(sections),
       cardSection = Map.unmodifiable(cardSection);

  final List<String> order;
  final Set<String> hidden;

  /// 分组定义，顺序即渲染顺序。
  final List<DashboardSection> sections;

  /// 卡片编号 → 分组编号；未登记归属的卡片不属于任何分组。
  final Map<String, String> cardSection;

  /// 按编号查找分组。
  DashboardSection? sectionOf(String id) {
    for (final section in sections) {
      if (section.id == id) return section;
    }
    return null;
  }

  /// 返回某张卡片所属的分组；不属于分组时返回 null。
  DashboardSection? sectionOfCard(String cardId) {
    final String? id = cardSection[cardId];
    return id == null ? null : sectionOf(id);
  }

  /// 判断两个卡片是否属于同一分组；都属于无分组时也视为同组。
  bool sameSection(String first, String second) =>
      cardSection[first] == cardSection[second];

  /// 去除损坏和重复编号，追加新卡片并强制恢复必需项。
  DashboardLayout reconcile(List<DashboardCardDefinition> cards) {
    final ids = <String>{};
    final normalized = <String>[];
    for (final id in [...order, ...cards.map((card) => card.id)]) {
      if (id.trim().isNotEmpty && ids.add(id)) normalized.add(id);
    }
    final requiredIds = cards
        .where((card) => card.required)
        .map((card) => card.id)
        .toSet();
    // 从登记表补齐分组：以首次出现的登记顺序建立，标题取登记值。
    final nextSections = <DashboardSection>[...sections];
    final knownSections = <String>{for (final s in nextSections) s.id};
    final nextCardSection = <String, String>{...cardSection};
    for (final card in cards) {
      final String? declared = card.sectionTitle;
      if (declared == null || declared.trim().isEmpty) continue;
      final String sectionId = declared.trim();
      if (knownSections.add(sectionId)) {
        nextSections.add(DashboardSection(id: sectionId, title: sectionId));
      }
      // 只有尚未归属的卡片才按登记值补默认归属，用户改动优先。
      nextCardSection.putIfAbsent(card.id, () => sectionId);
    }
    // 只保留仍存在的卡片和分组，避免陈旧编号堆积。
    final aliveCards = ids;
    final aliveSections = knownSections;
    nextCardSection.removeWhere(
      (cardId, sectionId) =>
          !aliveCards.contains(cardId) || !aliveSections.contains(sectionId),
    );
    return DashboardLayout(
      order: normalized,
      hidden: <String>{
        ...hidden,
        // 首次出现的卡片若声明默认隐藏，则自动加入隐藏集合。
        ...cards
            .where((card) => card.defaultHidden && !order.contains(card.id))
            .map((card) => card.id),
      }.where((id) => id.trim().isNotEmpty && !requiredIds.contains(id)),
      sections: nextSections,
      cardSection: nextCardSection,
    );
  }

  /// 判断卡片所在分组是否被整组收起；不属于分组时永远可见。
  bool _sectionHiddenFor(String cardId) =>
      sectionOfCard(cardId)?.hidden ?? false;

  /// 根据登记表筛出可见卡片，条件不满足时只跳过绘制。
  /// 被整组收起的分组里的卡片同样不参与渲染。
  List<DashboardCardDefinition> visibleCards(
    List<DashboardCardDefinition> cards,
  ) {
    final byId = <String, DashboardCardDefinition>{};
    for (final card in cards) {
      if (card.id.trim().isNotEmpty) byId.putIfAbsent(card.id, () => card);
    }
    return [
      for (final id in order)
        if (byId[id] != null &&
            byId[id]!.available &&
            !hidden.contains(id) &&
            !_sectionHiddenFor(id))
          byId[id]!,
    ];
  }

  /// 按 [order] 输出可见卡片，分组只决定标题出现的位置。
  ///
  /// 不按分组重排：一张卡片插进别的分组后，仍然留在它原来的相对位置，
  /// 标题在首次遇到该分组时出现一次。这样拖动只影响顺序，不会把整块内容挪走。
  List<DashboardCardDefinition> visibleCardsInOrder(
    List<DashboardCardDefinition> cards, {
    bool includeFoldedSections = false,
  }) {
    final visible = visibleCards(cards);
    if (!includeFoldedSections) return visible;
    // 编辑态需要让被收起的分组仍占一个标题位置，否则收起后再没有入口展开。
    // 这里只把卡片重新纳入列表供渲染层跳过，标题由渲染层按 hidden 决定。
    final shown = <String>{for (final card in visible) card.id};
    final byId = <String, DashboardCardDefinition>{};
    for (final card in cards) {
      if (card.id.trim().isNotEmpty) byId.putIfAbsent(card.id, () => card);
    }
    return <DashboardCardDefinition>[
      for (final id in order)
        if (byId[id] != null &&
            byId[id]!.available &&
            !hidden.contains(id) &&
            (shown.contains(id) || _sectionHiddenFor(id)))
          byId[id]!,
    ];
  }

  /// 设置可选卡片的隐藏状态，必需卡片始终保持显示。
  DashboardLayout setHidden(
    String id,
    bool value,
    List<DashboardCardDefinition> cards,
  ) {
    final next = {...hidden};
    if (value && !cards.any((card) => card.id == id && card.required)) {
      next.add(id);
    } else {
      next.remove(id);
    }
    return DashboardLayout(
      order: order,
      hidden: next,
      sections: sections,
      cardSection: cardSection,
    ).reconcile(cards);
  }

  /// 重新添加卡片时移到完整顺序末尾，并保留其他卡片的隐藏状态。
  DashboardLayout addLast(String id, List<DashboardCardDefinition> cards) {
    final current = reconcile(cards);
    if (!cards.any((card) => card.id == id)) return current;
    return DashboardLayout(
      order: [...current.order.where((item) => item != id), id],
      hidden: current.hidden.where((item) => item != id),
      sections: current.sections,
      cardSection: current.cardSection,
    ).reconcile(cards);
  }

  /// 将一个编号移动到目标编号前后，保留其余未知及暂不可用项的位置。
  DashboardLayout move(String id, String target, {bool after = false}) {
    if (id == target || !order.contains(id) || !order.contains(target)) {
      return this;
    }
    final next = [...order]..remove(id);
    next.insert(next.indexOf(target) + (after ? 1 : 0), id);
    return DashboardLayout(
      order: next,
      hidden: hidden,
      sections: sections,
      cardSection: cardSection,
    );
  }

  /// 把卡片改归属到另一个分组；用于用户确认跨组移动之后。
  DashboardLayout reassign(String cardId, String? sectionId) {
    if (!order.contains(cardId)) return this;
    final next = <String, String>{...cardSection};
    if (sectionId == null) {
      next.remove(cardId);
    } else {
      next[cardId] = sectionId;
    }
    return DashboardLayout(
      order: order,
      hidden: hidden,
      sections: sections,
      cardSection: next,
    );
  }

  /// 重命名分组；空标题被忽略，避免渲染出无标题的区域。
  DashboardLayout renameSection(String id, String title) {
    final String trimmed = title.trim();
    if (trimmed.isEmpty) return this;
    return DashboardLayout(
      order: order,
      hidden: hidden,
      sections: <DashboardSection>[
        for (final section in sections)
          section.id == id ? section.copyWith(title: trimmed) : section,
      ],
      cardSection: cardSection,
    );
  }

  /// 启用或停用分组标题；停用后卡片仍显示，只是不再画标题。
  DashboardLayout setSectionEnabled(String id, bool enabled) => DashboardLayout(
    order: order,
    hidden: hidden,
    sections: <DashboardSection>[
      for (final section in sections)
        section.id == id ? section.copyWith(enabled: enabled) : section,
    ],
    cardSection: cardSection,
  );

  /// 整组收起或恢复；必需分组不受影响。
  DashboardLayout setSectionHidden(String id, bool value) => DashboardLayout(
    order: order,
    hidden: hidden,
    sections: <DashboardSection>[
      for (final section in sections)
        section.id == id ? section.copyWith(hidden: value) : section,
    ],
    cardSection: cardSection,
  );

  /// 把整个分组连同其卡片移动到另一分组前后。
  DashboardLayout moveSection(String id, String target, {bool after = false}) {
    if (id == target) return this;
    final ids = <String>[for (final section in sections) section.id];
    if (!ids.contains(id) || !ids.contains(target)) return this;
    final next = [...sections]..removeWhere((section) => section.id == id);
    final section = sections.firstWhere((item) => item.id == id);
    final int anchor = next.indexWhere((item) => item.id == target);
    next.insert(anchor + (after ? 1 : 0), section);
    // 渲染顺序由 order 决定，必须同时重排：把该分组的卡片聚成连续块，
    // 按 sections 的新顺序拼接，未归属分组的卡片附在最后。
    final moved = <String>[];
    final placed = <String>{};
    for (final item in next) {
      for (final cardId in order) {
        if (cardSection[cardId] == item.id && placed.add(cardId)) {
          moved.add(cardId);
        }
      }
    }
    for (final cardId in order) {
      if (!placed.contains(cardId)) moved.add(cardId);
    }
    return DashboardLayout(
      order: moved,
      hidden: hidden,
      sections: next,
      cardSection: cardSection,
    );
  }

  /// 保存到本机 JSON；分组字段缺省时不写入，保持旧格式可读。
  Map<String, Object?> toJson() => <String, Object?>{
    'order': order,
    'hidden': hidden.toList(),
    if (sections.isNotEmpty)
      'sections': <Object?>[for (final s in sections) s.toJson()],
    if (cardSection.isNotEmpty) 'cardSection': cardSection,
  };

  /// 从已解码 JSON 读取；缺少分组字段时按旧格式返回。
  static DashboardLayout fromJson(Map<Object?, Object?> json) {
    final Object? order = json['order'];
    final Object? hidden = json['hidden'];
    final Object? rawSections = json['sections'];
    final Object? rawGroups = json['cardSection'];
    final sections = <DashboardSection>[];
    if (rawSections is List) {
      for (final value in rawSections) {
        final parsed = DashboardSection.tryParse(value);
        if (parsed != null) sections.add(parsed);
      }
    }
    final groups = <String, String>{};
    if (rawGroups is Map) {
      rawGroups.forEach((key, value) {
        if (key is String && value is String && value.trim().isNotEmpty) {
          groups[key] = value;
        }
      });
    }
    return DashboardLayout(
      order: order is List ? order.whereType<String>() : const [],
      hidden: hidden is List ? hidden.whereType<String>() : const [],
      sections: sections,
      cardSection: groups,
    );
  }
}
