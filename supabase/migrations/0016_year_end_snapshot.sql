-- 0016: 12月末(年末締め)の資産残高を、通常の「12月」とは別に保存できるようにする
-- 実行: Supabase Dashboard → SQL Editor → New query → このファイルの内容を貼り付け → Run
--
-- ・資産残高: asset_snapshots に is_year_end 列を追加 (12月末の行だけ true)
-- ・支払予定(支出): transactions の source を 'year_end_manual' にして保存するので、こちらは変更なし
-- 既存のテーブルに列を足すだけなので、権限(grant)の追加は不要

alter table asset_snapshots
  add column if not exists is_year_end boolean not null default false;

-- 一意キーに is_year_end を加える (同じ口座・同じ日付に「12月」と「12月末」の2つを持てるように)
drop index if exists asset_snapshots_shared_unique;
drop index if exists asset_snapshots_member_unique;

create unique index if not exists asset_snapshots_shared_unique
  on asset_snapshots(account_id, snapshot_date, is_year_end)
  where member_id is null;

create unique index if not exists asset_snapshots_member_unique
  on asset_snapshots(account_id, snapshot_date, member_id, is_year_end)
  where member_id is not null;

-- 年末の記録は 12月31日 にしか作れないようにする
alter table asset_snapshots drop constraint if exists asset_snapshots_year_end_dec31;
alter table asset_snapshots add constraint asset_snapshots_year_end_dec31
  check (not is_year_end or (extract(month from snapshot_date) = 12 and extract(day from snapshot_date) = 31));

-- API に新しい列をすぐ認識させる
notify pgrst, 'reload schema';
