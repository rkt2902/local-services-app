import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_links.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_status_color.dart';
import '../../../core/utils/error_utils.dart';
import '../../../core/widgets/app_confirm_dialog.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_filter_chip.dart';
import '../../../core/widgets/app_inline_error.dart';
import '../../../core/widgets/app_motion.dart';
import '../../../core/widgets/app_search_field.dart';
import '../../../core/widgets/app_status_badge.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/primary_action_button.dart';
import '../application/admin_labels.dart';
import '../application/admin_providers.dart';
import '../data/admin_inbox_models.dart';
import '../data/admin_invite_models.dart';
import 'widgets/admin_action_dialogs.dart';
import 'widgets/admin_panel_widgets.dart';
import 'widgets/admin_stat_widgets.dart';

const _inboxRoute = '/admin/caixa-entrada';

/// Caixa de entrada (`/admin/caixa-entrada`, 0086): os emails que chegam a
/// suporte@projardim.pt (cópia gravada pelo Email Worker da Cloudflare; o
/// Gmail continua a recebê-los). Lista à esquerda, email à direita, com a
/// conta de quem escreveu, "Abrir caso" e "Responder" pelo Brevo.
class AdminInboxPage extends StatelessWidget {
  const AdminInboxPage({this.selectedId, super.key});

  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final id = selectedId;
    return AdminSplitView(
      list: AdminInboxList(selectedId: id),
      detailKey: id,
      detailBuilder: id == null
          ? null
          : (overlay) => AdminInboxDetailPanel(
              key: ValueKey(id),
              messageId: id,
              onClose: overlay ? () => context.go(_inboxRoute) : null,
            ),
      emptyDetail: const AppEmptyState(
        icon: Icons.inbox_outlined,
        title: 'Escolha um email',
        message:
            'O email abre aqui, com a conta de quem escreveu, o caso e as '
            'respostas.',
      ),
    );
  }
}

class AdminInboxList extends ConsumerStatefulWidget {
  const AdminInboxList({this.selectedId, super.key});

  final String? selectedId;

  @override
  ConsumerState<AdminInboxList> createState() => _AdminInboxListState();
}

class _AdminInboxListState extends ConsumerState<AdminInboxList> {
  final _search = TextEditingController();
  AdminInboxBox _box = AdminInboxBox.inbox;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final query = (box: _box, search: _query);
    final itemsAsync = ref.watch(adminInboxProvider(query));
    final unread = itemsAsync.asData?.value.firstOrNull?.unreadCount;

    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminInboxProvider(query).future),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        children: [
          Text(
            'Caixa de entrada',
            style: textTheme.titleLarge?.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Emails para suporte@projardim.pt. O Gmail continua a recebê-los; '
            'os anexos ficam lá.',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final b in AdminInboxBox.values)
                AppFilterChip(
                  label: b == AdminInboxBox.unread && (unread ?? 0) > 0
                      ? '${b.label} ($unread)'
                      : b.label,
                  selected: b == _box,
                  onPressed: () => setState(() => _box = b),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AppSearchField(
            controller: _search,
            hintText: 'Procurar por remetente ou assunto',
            onSubmitted: (v) => setState(() => _query = v.trim()),
            onClear: () => setState(() => _query = ''),
          ),
          const SizedBox(height: AppSpacing.sm),
          itemsAsync.when(
            loading: () => const AdminLoadingBlocks(count: 3, height: 76),
            error: (e, _) => AppInlineError(
              message: isMissingRpcError(e)
                  ? 'Falta aplicar a migration 0086 na base de dados.'
                  : friendlyError(e),
              onRetry: () => ref.invalidate(adminInboxProvider(query)),
            ),
            data: (items) => items.isEmpty
                ? AppEmptyState(
                    icon: Icons.inbox_outlined,
                    title: _query.isEmpty ? 'Sem emails' : 'Sem resultados',
                    message: _query.isEmpty
                        ? 'Os emails para suporte@ aparecem aqui depois de o '
                              'Email Worker estar ligado (SETUP, secção 11).'
                        : 'Nenhum email para "$_query".',
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, item) in items.indexed) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.xs),
                        AppStaggeredEntrance(
                          index: i < 6 ? i : 6,
                          child: AdminInboxRow(
                            item: item,
                            selected: item.id == widget.selectedId,
                            onPressed: () =>
                                context.go('$_inboxRoute/${item.id}'),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class AdminInboxRow extends StatelessWidget {
  const AdminInboxRow({
    required this.item,
    required this.onPressed,
    this.selected = false,
    super.key,
  });

  final AdminInboxItem item;
  final VoidCallback onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final secondary = textTheme.bodySmall?.copyWith(
      color: AppColors.textSecondary,
    );
    final weight = item.unread ? FontWeight.w700 : null;
    return AdminListTileCard(
      selected: selected,
      onPressed: onPressed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (item.unread) ...[
                Container(
                  width: AppSizes.unreadDot,
                  height: AppSizes.unreadDot,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              Expanded(
                child: Text(
                  item.senderLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: weight,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(adminRelativeDateLabel(item.receivedAt), style: secondary),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            item.subject.isEmpty ? '(sem assunto)' : item.subject,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: weight,
            ),
          ),
          Text(
            item.snippet,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: secondary,
          ),
          if (item.person != null ||
              item.caseNumber != null ||
              item.repliedAt != null ||
              item.invited ||
              item.attachments > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xxs,
              runSpacing: AppSpacing.xxs,
              children: [
                if (item.person != null)
                  AppStatusBadge(
                    label: item.person!.roleLabel,
                    statusColor: AppStatusColor.info,
                    dense: true,
                  ),
                if (item.invited)
                  const AppStatusBadge(
                    label: 'Convidado',
                    statusColor: AppStatusColor.waiting,
                    dense: true,
                  ),
                if (item.caseNumber != null)
                  AppStatusBadge(
                    label: 'Caso #${item.caseNumber}',
                    statusColor: AppStatusColor.neutral,
                    dense: true,
                  ),
                if (item.repliedAt != null)
                  const AppStatusBadge(
                    label: 'Respondido',
                    statusColor: AppStatusColor.success,
                    dense: true,
                  ),
                if (item.attachments > 0)
                  AppStatusBadge(
                    label: item.attachments == 1
                        ? '1 anexo'
                        : '${item.attachments} anexos',
                    statusColor: AppStatusColor.neutral,
                    dense: true,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Ficha de um email com as ações.
class AdminInboxDetailPanel extends ConsumerStatefulWidget {
  const AdminInboxDetailPanel({
    required this.messageId,
    this.onClose,
    super.key,
  });

  final String messageId;
  final VoidCallback? onClose;

  @override
  ConsumerState<AdminInboxDetailPanel> createState() =>
      _AdminInboxDetailPanelState();
}

class _AdminInboxDetailPanelState extends ConsumerState<AdminInboxDetailPanel> {
  final _reply = TextEditingController();
  late final _signedBy = TextEditingController(
    text: ref.read(adminSignatureProvider),
  );
  bool _sending = false;
  bool _opened = false;

  @override
  void initState() {
    super.initState();
    _reply.addListener(_rebuild);
    _signedBy.addListener(_rebuild);
  }

  @override
  void dispose() {
    _reply.dispose();
    _signedBy.dispose();
    super.dispose();
  }

  void _rebuild() => setState(() {});

  void _refreshList() => ref.invalidate(adminInboxProvider);

  Future<void> _send(AdminInboxMessage m) async {
    final text = buildAdminInboxReplyText(
      body: _reply.text,
      signedBy: _signedBy.text,
      supportEmail: AppLinks.supportEmail,
      original: m,
    );
    final ok = await AppConfirmDialog.show(
      context,
      icon: Icons.reply_rounded,
      title: 'Responder a ${m.fromEmail}?',
      message:
          'Sai de suporte@projardim.pt, na mesma conversa. '
          '${m.caseId == null ? '' : 'Fica também como resposta no caso #${m.caseNumber}. '}'
          'Não dá para desfazer.',
      confirmLabel: 'Enviar',
    );
    if (ok != true || !mounted) return;
    setState(() => _sending = true);
    final toast = AppToast.of(context);
    try {
      await ref.read(adminRepositoryProvider).sendInboxReply(m.id, text);
      if (!mounted) return;
      ref.read(adminSignatureProvider.notifier).update(_signedBy.text);
      toast.show('Resposta enviada.');
      _reply.clear();
      ref.invalidate(adminInboxMessageProvider(m.id));
      _refreshList();
      if (m.caseId != null) ref.invalidate(adminCaseDetailProvider(m.caseId!));
    } on AdminInviteException catch (e) {
      toast.error(e.message);
      ref.invalidate(adminInboxMessageProvider(m.id));
    } catch (e) {
      toast.error(friendlyError(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _setFlags(
    AdminInboxMessage m, {
    bool? read,
    bool? archived,
    required String message,
  }) async {
    final toast = AppToast.of(context);
    final repo = ref.read(adminRepositoryProvider);
    try {
      await repo.setInboxFlags(m.id, read: read, archived: archived);
      if (!mounted) return;
      if (archived == true || read == false) {
        context.go(_inboxRoute);
        toast.show(message);
        _refreshList();
        return;
      }
      toast.show(message);
      ref.invalidate(adminInboxMessageProvider(m.id));
      _refreshList();
    } catch (e) {
      toast.error(friendlyError(e));
    }
  }

  Future<void> _openCase(AdminInboxMessage m) async {
    final caseId = await showAdminCreateCaseDialog(
      context,
      ref,
      personId: m.person?.id,
      initialSummary: [
        if (m.subject.isNotEmpty) m.subject,
        m.bodyText.trim().replaceAll(RegExp(r'\s+'), ' '),
      ].join(': ').characters.take(500).toString(),
      initialContactEmail: m.fromEmail,
    );
    if (caseId == null || !mounted) return;
    final toast = AppToast.of(context);
    try {
      await ref.read(adminRepositoryProvider).linkInboxCase(m.id, caseId);
      if (!mounted) return;
      toast.show('Caso aberto e ligado a este email.');
      ref.invalidate(adminInboxMessageProvider(m.id));
      _refreshList();
      ref.invalidate(adminCasesProvider);
    } catch (e) {
      toast.error(friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final messageAsync = ref.watch(adminInboxMessageProvider(widget.messageId));
    // Abrir marca como lido na BD: a lista atualiza a bolinha.
    if (!_opened && messageAsync.hasValue) {
      _opened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refreshList();
      });
    }
    return messageAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: AdminLoadingBlocks(),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: AppInlineError(
          message: friendlyError(e),
          onRetry: () =>
              ref.invalidate(adminInboxMessageProvider(widget.messageId)),
        ),
      ),
      data: (m) => _buildDetail(context, m),
    );
  }

  Widget _buildDetail(BuildContext context, AdminInboxMessage m) {
    final textTheme = Theme.of(context).textTheme;
    final secondary = textTheme.bodySmall?.copyWith(
      color: AppColors.textSecondary,
    );
    final canSend =
        _reply.text.trim().length >= 2 &&
        _signedBy.text.trim().length >= 2 &&
        !_sending;
    final person = m.person;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.onClose != null)
              IconButton(
                tooltip: 'Voltar à lista',
                onPressed: widget.onClose,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            Expanded(
              child: Text(
                m.subject.isEmpty ? '(sem assunto)' : m.subject,
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AppStaggeredEntrance(
          index: 0,
          child: AdminPanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.senderLabel,
                  style: textTheme.titleSmall?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                SelectableText(m.fromEmail, style: secondary),
                Text(
                  [
                    adminDateTimeLabel(m.receivedAt),
                    if (m.earlierCount > 0)
                      '${m.earlierCount} ${m.earlierCount == 1 ? 'outro email' : 'outros emails'} desta pessoa',
                  ].join(' · '),
                  style: secondary,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (person != null)
                      ActionChip(
                        avatar: const Icon(
                          Icons.person_outline_rounded,
                          size: AppSizes.inlineIcon,
                        ),
                        label: Text(
                          '${person.roleLabel}: ${person.name ?? 'sem nome'}',
                        ),
                        onPressed: () => context.go(person.adminRoute),
                      )
                    else
                      Text(
                        'Sem conta na app com este email.',
                        style: secondary,
                      ),
                    if (m.invited)
                      AppStatusBadge(
                        label: m.optedOut
                            ? 'Convidado · não quer convites'
                            : 'Convidado',
                        statusColor: AppStatusColor.waiting,
                        dense: true,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppStaggeredEntrance(
          index: 1,
          child: AdminPanelCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  m.bodyText.trim().isEmpty ? '(email sem texto)' : m.bodyText,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                if (m.attachments.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Anexos (abrir no Gmail): '
                    '${m.attachments.map((a) => a.filename).join(', ')}',
                    style: secondary,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppStaggeredEntrance(
          index: 2,
          child: Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              if (m.caseId == null)
                OutlinedButton.icon(
                  onPressed: () => _openCase(m),
                  icon: const Icon(
                    Icons.support_agent_rounded,
                    size: AppSizes.inlineIcon,
                  ),
                  label: const Text('Abrir caso'),
                )
              else
                OutlinedButton.icon(
                  onPressed: () => context.go('/admin/suporte/${m.caseId}'),
                  icon: const Icon(
                    Icons.support_agent_rounded,
                    size: AppSizes.inlineIcon,
                  ),
                  label: Text(
                    'Caso #${m.caseNumber}'
                    '${m.caseStatus == null ? '' : ' · ${AdminCaseStatusLabel.of(m.caseStatus)}'}',
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () => _setFlags(
                  m,
                  archived: !m.archived,
                  message: m.archived ? 'Voltou à entrada.' : 'Arquivado.',
                ),
                icon: Icon(
                  m.archived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                  size: AppSizes.inlineIcon,
                ),
                label: Text(m.archived ? 'Voltar à entrada' : 'Arquivar'),
              ),
              TextButton(
                onPressed: () =>
                    _setFlags(m, read: false, message: 'Marcado como por ler.'),
                child: const Text('Marcar como por ler'),
              ),
            ],
          ),
        ),
        if (m.replies.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Respostas',
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final r in m.replies) ...[
            AdminInboxReplyCard(reply: r),
            const SizedBox(height: AppSpacing.xs),
          ],
        ],
        const SizedBox(height: AppSpacing.lg),
        AdminPanelCard(
          title: 'Responder',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: _reply,
                label: 'Resposta',
                hintText: 'Bom dia, ...',
                minLines: 4,
                maxLines: 12,
                textInputAction: TextInputAction.newline,
              ),
              const SizedBox(height: AppSpacing.xs),
              AppTextField(
                controller: _signedBy,
                label: 'Assinado por',
                hintText: 'O seu nome',
                helperText:
                    'Junta "Com os melhores cumprimentos", o seu nome, '
                    'ProJardim e o email original citado.',
              ),
              const SizedBox(height: AppSpacing.sm),
              PrimaryActionButton(
                label: 'Enviar resposta',
                isLoading: _sending,
                onPressed: canSend ? () => _send(m) : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Rótulo curto do estado de um caso.
abstract final class AdminCaseStatusLabel {
  static String of(String? status) => switch (status) {
    'open' => 'aberto',
    'waiting_user' => 'à espera da pessoa',
    'resolved' => 'fechado',
    _ => status ?? '',
  };
}

class AdminInboxReplyCard extends StatelessWidget {
  const AdminInboxReplyCard({required this.reply, super.key});

  final AdminInboxReply reply;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final r = reply;
    final color = switch (r.status) {
      AdminInviteStatus.sent => AppStatusColor.success,
      AdminInviteStatus.failed => AppStatusColor.cancelled,
      AdminInviteStatus.pending => AppStatusColor.waiting,
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  [
                    adminDateTimeLabel(r.sentAt ?? r.createdAt),
                    ?r.adminEmail,
                  ].join(' · '),
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              AppStatusBadge(
                label: r.status.label,
                statusColor: color,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          SelectableText(
            r.bodyText,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.textPrimary),
          ),
          if (r.status == AdminInviteStatus.failed && r.error != null)
            Text(
              r.error!,
              style: textTheme.bodySmall?.copyWith(
                color: AppStatusColor.cancelled.foreground,
              ),
            ),
        ],
      ),
    );
  }
}
