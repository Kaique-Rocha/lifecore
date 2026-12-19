# Sprint 02.2

Commit b1b8bacc14a658e48ce200450849dd72ba11dc11: conclusão/reabertura de tarefas e edição de progresso de metas, com filtro por usuário e confirmação de retorno da atualização.

Auditoria do banco: profiles, ledger_entries, tasks, habits, goals e daily_checkins existem e têm RLS habilitado. tasks.completed é booleano; goals.progress é inteiro entre 0 e 100. Nenhuma alteração de esquema foi realizada.

Pendências: histórico diário individual de hábitos, categorias financeiras, dívidas, auditoria das políticas RLS, compilação Flutter e testes integrados com duas contas. RLS habilitado não comprova isolamento correto. Não houve execução confirmada de testes nem contratação de recursos pagos.
