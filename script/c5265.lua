-- WXDi-P06-003 マイアズマ・ラビリンス (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- 以下の４つからあなたのセンタールリグのレベル１につき１つまで選ぶ。
-- ①対戦相手のシグニ１体を対象とし、ターン終了時まで、それのパワーを－12000する。
-- ②あなたのトラッシュからシグニ１枚を対象とし、それを場に出す。
-- ③あなたのトラッシュからシグニ１枚を対象とし、それを手札に加える。
-- ④各プレイヤーは自分のデッキの上からカードを７枚トラッシュに置く。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.DreamColors(tp)>=3 end)
  e1:SetDeclare(function(e,tp)
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    local n=math.min(4,lc and lc:GetLevel() or 0)
    local m=0
    if n>0 then for _,i in ipairs(Duel.SelectModes(tp,0,n,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2),aux.Stringid(id,3))) do m=m|(1<<i) end end
    e:SetLabel(m)
  end)
  -- 위에서부터 차례로(④는 마지막, FAQ 2). 같은 것은 두 번 고를 수 없다(FAQ 3)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m&1~=0 then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then aux.AddPower(e,tc,-12000) end  -- [まで] ターン終了時まで
    end
    if m&2~=0 then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
      if tc then Duel.PutOnField(tc,tp) end
    end
    if m&4~=0 then
      local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
      if tc then Duel.SendToHand(tc) end
    end
    if m&8~=0 then
      for _,p in ipairs{tp,1-tp} do
        local g=Duel.GetDecktopGroup(p,7)
        if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
      end
    end
  end)
  c:RegisterEffect(e1)
end
-- 「【ドリームチーム】合計３種類以上の色を持つ」: 내 루리그 3체가 가진 색의 종류 수
function s.DreamColors(tp)
  local bits=0
  for x in Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,nil):Iter() do bits=bits|x:GetColor() end
  local n=0
  for _,col in ipairs{COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK} do if bits&col~=0 then n=n+1 end end
  return n
end
