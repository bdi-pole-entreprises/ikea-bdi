-- THE ACCESS RULES AND THE FIGURES, TESTED ON THE REAL DATABASE WITHOUT CHANGING IT.
-- Five invented students order, three pay, a price changes, an admin marks, the site closes and the cycle is archived.
-- It is ONE statement that always ends in an error on purpose, and the error undoes everything. THE ERROR IS THE RESULT.
-- Run:  npx supabase@2.109.1 db query --linked -f supabase/test_rules.sql
-- Right: it starts with UNDONE, it holds no FAIL, and each figure is the one between its brackets.
-- It is not a migration, on purpose. It refuses to run if `orders` holds rows, so as not to lock a cycle in progress.
do $$
declare r text:=''; n int; m numeric; i int; u uuid[]; adm text; it jsonb; k text;
begin
 if exists (select 1 from public.orders) then raise exception 'orders is not empty: run it before the opening'; end if;
 select email into adm from public.admins order by email limit 1;
 for i in 1..5 loop
  u[i]:=gen_random_uuid(); insert into auth.users(id,email,aud,role) values(u[i],'t'||i||'@example.invalid','authenticated','authenticated');
 end loop;
 update public.settings set deadline=now()+interval '1 hour';
 for i in 1..5 loop
  it:=jsonb_build_object('articles',jsonb_build_array(jsonb_build_object('id','pillow-sandgrasmal','category','bedroom','quantity',i,'price_charged',4.5,'price_ikea',4.49,'subtotal',4.5*i)),
   'total_units',i,'subtotal_charged',4.5*i,'delivery_fee',round(4.5*i*.05,2),'total_charged',round(4.5*i*1.05,2),'total_ikea',4.49*i);
  perform set_config('request.jwt.claims',json_build_object('sub',u[i],'email','t'||i||'@example.invalid','role','authenticated')::text,true);
  set local role authenticated;
  insert into public.orders(user_id,email,name,items,profile) values(u[i],'t'||i||'@example.invalid','x',it,jsonb_build_object('first_name','T'||i,'last_name','Test','phone','+33 6','room','R'||i,'arrival_date','2027-02-01'));
  select count(*) into n from public.orders; if n<>1 then r:=r||'FAIL t'||i||' sees '||n||'; '; end if;
  reset role;
 end loop;
 select count(*) into n from public.orders where name like 'T% Test' and room like 'R%'; r:=r||'5 orders with name and room='||(n=5)||'; ';
 set local role authenticated;
 foreach k in array array['update public.products set charged_price=0','update public.settings set deadline=now()+interval ''9 days''','update public.orders set "Observations"=''x''','update public.orders set payment_method=''cash''','update public.orders set issue_ids=''[]''','update public.orders set collected_at=now()','delete from public.orders','select 1 from public.purchase_cart','select 1 from public.purchase_totals','insert into public.admins(email) values(''t5@example.invalid'')'] loop
  begin execute k; get diagnostics n=row_count; if n>0 then r:=r||'FAIL allowed: '||k||'; '; end if; exception when insufficient_privilege then null; end;
 end loop; r:=r||'10 forbidden writes and reads tried; ';
 select count(*) into n from public.admins; r:=r||'student reads admins='||n||'; ';
 reset role;
 update public.orders set paid=true, payment_method='transfer' where user_id in (u[1],u[2],u[3]);
 select units into n from public.purchase_breakdown where product_id='pillow-sandgrasmal'; r:=r||'ordered='||n||'(15); ';
 select units into n from public.purchase_cart where product_id='pillow-sandgrasmal'; r:=r||'to buy='||n||'(6); ';
 select units into n from public.purchase_totals; r:=r||'total units='||n||'(15); ';
 update public.products set corrected_price=5.5 where id='pillow-sandgrasmal';
 select sum((coalesce(p.corrected_price,p.charged_price)-(a->>'price_charged')::numeric)*(a->>'quantity')::int) into m from public.orders o cross join lateral jsonb_array_elements(o.items->'articles') a join public.products p on p.id=a->>'id' where o.user_id=u[3]; r:=r||'t3 owes='||m||'(3); ';
 perform set_config('request.jwt.claims',json_build_object('sub',gen_random_uuid(),'email',upper(adm),'role','authenticated')::text,true);
 set local role authenticated; select count(*) into n from public.orders; r:=r||'admin in capitals sees='||n||'(5); ';
 perform public.set_cash_in_safe('t1@example.invalid',true); perform public.set_item_issue('t1@example.invalid','pillow-sandgrasmal',true); reset role;
 select count(*) into n from public.orders where cash_in_safe_at is not null and issue_ids ? 'pillow-sandgrasmal'; r:=r||'cash and problem marks='||n||'(1); ';
 update public.settings set deadline=now()-interval '1 minute';
 perform set_config('request.jwt.claims',json_build_object('sub',u[4],'email','t4@example.invalid','role','authenticated')::text,true);
 set local role authenticated; begin update public.orders set order_confirmed=true where user_id=u[4]; get diagnostics n=row_count; r:=r||'after closing edits='||n||'; '; exception when others then r:=r||'after closing refused; '; end; reset role;
 insert into public.orders_archive select 'TEST',now(),o.* from public.orders o; delete from public.orders;
 delete from auth.users x where lower(x.email) not in (select lower(email) from public.admins);
 update public.products set corrected_price=null where corrected_price is not null;
 select count(*) into n from public.orders_archive where cycle='TEST'; r:=r||'archived='||n||'(5); ';
 select count(*) into n from public.purchase_breakdown; r:=r||'figures after reset='||n||'(0); ';
 set local role authenticated; select count(*) into n from public.orders_archive; r:=r||'student sees archive='||n||'; '; reset role;
 raise exception 'UNDONE: %',r;
end $$;
