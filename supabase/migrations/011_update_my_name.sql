-- 会員が自分の名前を「設定」から変えられるようにする
-- （会員の種類＝協働会員／正会員は変えられません。管理者だけが変えられます）
-- Supabase の SQL Editor に貼り付けて「Run」を押すだけで大丈夫です。何度実行しても問題ありません。

create or replace function public.update_my_name(p_name text)
returns text
language plpgsql security definer set search_path = public as $$
declare
  v_id uuid := public.current_member_id();
  v_old text;
  v_new text := regexp_replace(btrim(coalesce(p_name, '')), '[[:space:]　]+', ' ', 'g');
begin
  if v_id is null then
    raise exception '会員としてログインしていません';
  end if;
  if char_length(v_new) < 1 or char_length(v_new) > 40 then
    raise exception '名前は1〜40文字で入れてください';
  end if;

  select display_name into v_old from public.members where id = v_id;
  if v_old is null or v_old = v_new then
    return v_new;
  end if;

  update public.members set display_name = v_new where id = v_id;

  -- これまでのイベントの「参加する」も新しい名前にそろえる（同じ名前の記録がすでにある時はそのまま）
  update public.event_responses r set member_name = v_new
   where r.member_name = v_old
     and not exists (select 1 from public.event_responses x
                      where x.event_id = r.event_id and x.member_name = v_new);

  return v_new;
end;
$$;

revoke all on function public.update_my_name(text) from public, anon;
grant execute on function public.update_my_name(text) to authenticated;
