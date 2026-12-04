-- WXDi-P07-002 ENERGY DOOR (ピース)
-- 【使用条件】【ドリームチーム】合計３種類以上の色を持つ（あなたの場にいるルリグ３体がこの条件を満たす）
-- 以下の４つからあなたのセンタールリグのレベル１につき１つまで選ぶ。
-- ①あなたのトラッシュから《ガードアイコン》を持たないカードを２枚まで対象とし、それらをエナゾーンに置く。
-- ②カードを２枚引く。
-- ③対戦相手のレベル３以上のシグニ１体を対象とし、それをバニッシュする。
-- ④次の対戦相手のターンの間、あなたが対戦相手のルリグによって最初にダメージを受ける場合、代わりにダメージを受けない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCondition(function(e,tp) return s.DreamColors(tp)>=3 end)
  -- 같은 것은 두 번 고를 수 없다(FAQ 2)
  e1:SetDeclare(function(e,tp)
    local lc=Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()
    local n=math.min(4,lc and lc:GetLevel() or 0)
    local m=0
    if n>0 then for _,i in ipairs(Duel.SelectModes(tp,0,n,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2),aux.Stringid(id,3))) do m=m|(1<<i) end end
    e:SetLabel(m)
  end)
  -- 대상은 처리 전에 모두 고른다(FAQ 4). 코스트로 트래시에 간 카드도 ①의 대상(FAQ 3)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=e:GetLabel()
    s.ena,s.ban=Group.CreateGroup(),nil
    if m&1~=0 then s.ena=Duel.SelectTarget(tp,function(x) return not x:HasGuardIcon() end,tp,LOCATION_TRASH,0,0,2,nil) end
    if m&4~=0 then s.ban=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetLevel()>=3 end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst() end
  end)
  e1:SetOperation(function(e,tp)
    local m=e:GetLabel()
    if m&1~=0 then
      local g=s.ena:Filter(function(x) return x:IsRelateToEffect(e) end,nil)
      if g:GetCount()>0 then Duel.SendToEna(g) end
    end
    if m&2~=0 then Duel.Draw(tp,2) end
    if m&4~=0 and s.ban and s.ban:IsRelateToEffect(e) then Duel.Banish(s.ban) end
    if m&8~=0 then
      -- [の間] 次の対戦相手のターンの間. 상대 루리그에게서 받는 첫 데미지 한 번(【ダブルクラッシュ】여도 0장, FAQ 4)
      local e1=Effect.CreateEffect(e:GetHandler())
      e1:SetType(EFFECT_TYPE_FIELD)
      e1:SetCode(EFFECT_PREVENT_DAMAGE)
      e1:SetTargetRange(1,0)
      e1:SetValue(2)
      e1:SetCondition(function() return Duel.GetTurnPlayer()~=tp end)
      e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
      Duel.RegisterEffect(e1,tp)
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
