import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/localization/l10n_extension.dart';
import '../../../../design/design.dart';
import '../../../ai/presentation/providers/ai_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../wardrobe/data/models/wardrobe_enums.dart';
import '../../../wardrobe/presentation/providers/wardrobe_list_controller.dart';

class StylistChatScreen extends ConsumerStatefulWidget {
  const StylistChatScreen({super.key});

  @override
  ConsumerState<StylistChatScreen> createState() => _StylistChatScreenState();
}

class _StylistChatScreenState extends ConsumerState<StylistChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  final _focusNode = FocusNode();

  static const _quickPrompts = [
    'What should I wear today for a casual look?',
    'How do I style my black pants?',
    'What gaps exist in my capsule wardrobe?',
    'Suggest a smart-casual dinner outfit',
    'Which items have I not worn recently?',
  ];

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage([String? customText]) {
    final notifier = ref.read(stylistChatNotifierProvider.notifier);
    if (ref.read(stylistChatNotifierProvider).isLoading) return;

    final text = customText ?? _textController.text;
    if (text.trim().isEmpty) return;

    if (customText == null) {
      _textController.clear();
    }

    notifier.sendMessage(text);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(stylistChatNotifierProvider);

    // Auto-scroll on new message
    ref.listen(stylistChatNotifierProvider, (_, next) {
      _scrollToBottom();
    });

    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      appBar: AppBar(
        backgroundColor: AppColors.warmIvory,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.deepOlive),
          tooltip: context.l10n.backButton,
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'AI PERSONAL STYLIST',
              style: GoogleFonts.dmMono(
                fontSize: 9.5,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w700,
                color: AppColors.secondaryMutedText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              context.l10n.aiStylistConsultation,
              style: GoogleFonts.cormorantGaramond(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppColors.deepLuxuryAccent,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_outlined, color: AppColors.deepOlive),
            tooltip: 'New Consultation',
            onPressed: () {
              ref.read(stylistChatNotifierProvider.notifier).clearConversation();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              children: [
                // Messages List
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    itemCount: chatState.messages.length + (chatState.isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == chatState.messages.length && chatState.isLoading) {
                        return _buildTypingIndicator();
                      }

                      final message = chatState.messages[index];
                      return _buildMessageBubble(context, message);
                    },
                  ),
                ),

            // Error Notice if any
            if (chatState.error != null)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0x26FF5555),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0x4DFF5555)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 16, color: AppColors.danger),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        chatState.error!,
                        style: AppType.body(12, color: AppColors.softBlack),
                      ),
                    ),
                    if (chatState.lastFailedMessage != null)
                      TextButton(
                        onPressed: chatState.isLoading
                            ? null
                            : () => ref
                                .read(stylistChatNotifierProvider.notifier)
                                .retryLastMessage(),
                        child: const Text('Retry'),
                      ),
                  ],
                ),
              ),

            // Quick Starter Chips
            _buildQuickPrompts(chatState.isLoading),

            // Input Bar
            _buildInputBar(chatState.isLoading),
          ],
        ),
      ),
    ),
  ),
);
  }

  Widget _buildMessageBubble(
    BuildContext context,
    ChatMessage message,
  ) {
    final isUser = message.isUser;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              margin: const EdgeInsets.only(top: 2, right: 10),
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.deepLuxuryAccent,
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
              child: Center(
                child: Text(
                  'WS',
                  style: GoogleFonts.cormorantGaramond(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryCanvas,
                  ),
                ),
              ),
            ),
          ],
          Flexible(
            child: isUser
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.deepLuxuryAccent,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(
                      message.text,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        color: AppColors.primaryCanvas,
                        fontWeight: FontWeight.w500,
                        height: 1.45,
                      ),
                    ),
                  )
                : Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.warmStone,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppColors.lightSage,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'ATELIER CONSULTANT',
                              style: GoogleFonts.dmMono(
                                fontSize: 9.5,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w700,
                                color: AppColors.mutedSageGray,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          message.text,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            color: AppColors.botanicalCharcoal,
                            height: 1.5,
                          ),
                        ),

                        // Suggested Wardrobe Items (only active items owned by current user)
                        if (message.suggestedItemIds.isNotEmpty) ...[
                          Builder(
                            builder: (context) {
                              final userId =
                                  ref.watch(authControllerProvider).userId;
                              if (userId == null) {
                                return const SizedBox.shrink();
                              }
                              final wardrobeItems = ref
                                      .watch(wardrobeListControllerProvider(
                                          userId))
                                      .asData
                                      ?.value
                                      .items ??
                                  const [];
                              final matchedItems = wardrobeItems
                                  .where((item) =>
                                      item.status == WardrobeItemStatus.active &&
                                      message.suggestedItemIds
                                          .contains(item.id))
                                  .toList(growable: false);
                              if (matchedItems.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: matchedItems.map((item) {
                                    return ActionChip(
                                      avatar: const Icon(
                                        Icons.checkroom_outlined,
                                        size: 14,
                                        color: AppColors.deepOlive,
                                      ),
                                      label: Text(
                                        item.name,
                                        style: GoogleFonts.dmMono(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.deepOlive,
                                        ),
                                      ),
                                      backgroundColor:
                                          AppColors.sageSurfaceTint,
                                      side: const BorderSide(
                                        color: AppColors.hairline,
                                      ),
                                      onPressed: () =>
                                          context.push('/wardrobe/${item.id}'),
                                    );
                                  }).toList(growable: false),
                                ),
                              );
                            },
                          ),
                        ],

                        // Referenced Items or Gaps Chips
                        if (message.referencedGaps.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: message.referencedGaps.map((gap) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.sageSurfaceTint,
                                  borderRadius: BorderRadius.circular(2),
                                  border: Border.all(color: AppColors.hairline),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.lightbulb_outline,
                                      size: 12,
                                      color: AppColors.deepOlive,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      gap,
                                      style: GoogleFonts.dmMono(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.deepOlive,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
          if (isUser) const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            margin: const EdgeInsets.only(right: 10),
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.deepLuxuryAccent,
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
            child: Center(
              child: Text(
                'WS',
                style: GoogleFonts.cormorantGaramond(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryCanvas,
                ),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.warmStone,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.hairline),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.deepOlive,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Consulting wardrobe intelligence...',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppColors.mutedSageGray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickPrompts(bool isLoading) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _quickPrompts.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final prompt = _quickPrompts[index];
          return AppChip(
            label: prompt,
            selected: false,
            onTap: isLoading ? null : () => _sendMessage(prompt),
          );
        },
      ),
    );
  }

  Widget _buildInputBar(bool isLoading) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        MediaQuery.paddingOf(context).bottom + 12,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.warmStone,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.hairline),
        ),
        padding: const EdgeInsets.fromLTRB(18, 4, 6, 4),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _textController,
                focusNode: _focusNode,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  color: AppColors.botanicalCharcoal,
                ),
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: context.l10n.chatInputHint,
                  hintStyle: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    color: AppColors.mutedSageGray,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: 'Send message',
              child: Pressable(
                onTap: isLoading ? null : () => _sendMessage(),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isLoading ? AppColors.sageSurfaceTint : AppColors.deepLuxuryAccent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      Icons.arrow_upward,
                      size: 18,
                      color: isLoading ? AppColors.secondaryMutedText : AppColors.primaryCanvas,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
