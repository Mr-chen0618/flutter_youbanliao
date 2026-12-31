import '../../../../app/navigation/app_navigator.dart';
import '../../../../app/navigation/route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/model/home_model.dart';
import 'home_companion_card_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../messages/data/model/message_thread.dart';
import '../../../messages/presentation/providers/messages_provider.dart';
import '../../../../shared/widgets/feedback/app_toast.dart';
import 'home_discovery_card_widget.dart';

enum HomeCompanionLayout { classic, discoveryRow, discoveryGrid }

class HomeCompanionItemWidget extends ConsumerWidget {
  const HomeCompanionItemWidget({
    super.key,
    required this.person,
    this.layout = HomeCompanionLayout.classic,
  });

  final HomeCompanionModel person;
  final HomeCompanionLayout layout;

  void _openProfile(BuildContext context) {
    AppNavigator.pushNamed<void>(
      context,
      RouteNames.userDetail(person.id),
      arguments: layout == HomeCompanionLayout.classic || person.avatar.isEmpty
          ? person.id
          : (id: person.id, image: person.avatar),
    );
  }

  void _greet(BuildContext context, WidgetRef ref) {
    final greeting = ref
        .read(messagesProvider.notifier)
        .greet(person.name, person.avatar, peerId: person.id);
    if (greeting == null) {
      AppToast.show('请先解除黑名单');
      return;
    }
    if (!greeting.sent) {
      AppToast.show(MessageThread.waitingForReplyMessage);
    } else {
      HapticFeedback.lightImpact();
    }
    final id = greeting.id;
    AppNavigator.pushNamed<void>(context, RouteNames.chat(id), arguments: id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (layout) {
    HomeCompanionLayout.classic => HomeCompanionCardWidget(
      person: person,
      onInvite: () => _greet(context, ref),
      inviteLabel: '打招呼',
      onProfile: () => _openProfile(context),
    ),
    HomeCompanionLayout.discoveryRow => HomeDiscoveryRowCard(
      person: person,
      onGreeting: () => _greet(context, ref),
      onProfile: () => _openProfile(context),
    ),
    HomeCompanionLayout.discoveryGrid => HomeDiscoveryGridCard(
      person: person,
      onGreeting: () => _greet(context, ref),
      onProfile: () => _openProfile(context),
    ),
  };
}
