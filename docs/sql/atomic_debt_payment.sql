create or replace function public.record_debt_payment(p_debt_id uuid,p_cents bigint) returns void language plpgsql security invoker set search_path = '' as $$
declare d public.debts%rowtype;
begin
 if auth.uid() is null or p_cents is null or p_cents<=0 then raise exception 'Invalid payment'; end if;
 select * into d from public.debts where id=p_debt_id and user_id=auth.uid() for update;
 if not found or p_cents>d.cents-d.paid_cents then raise exception 'Invalid debt or amount'; end if;
 update public.debts set paid_cents=paid_cents+p_cents where id=d.id and user_id=auth.uid();
 insert into public.ledger_entries(user_id,description,cents,kind,category) values(auth.uid(),'Pagamento: '||d.title,p_cents,'expense','Dívidas');
end; $$;
revoke all on function public.record_debt_payment(uuid,bigint) from public,anon;
grant execute on function public.record_debt_payment(uuid,bigint) to authenticated;