-- SPDi43-27 サイゴニタツ バン
-- 【自】：このルリグのアタックが【ガード】されたとき、《緑》《無》を支払ってもよい。そうした場合、対戦相手にダメージを与える。
-- 【起】《ゲーム１回》インフレーション《緑×0》：対戦相手の手札を見る。その後、あなたのエナゾーンからシグニを３枚まで対象とし、それらを場に出す。数字１つを宣言する。次の対戦相手のターン終了時まで、あなたのすべてのシグニは【シャドウ（この方法で宣言した数字と同じパワーのシグニ）】を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_GUARDED)
  e1:SetOperation(function(e,tp)
    if Duel.CanPayEna(tp,"{G}{C}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{G}{C}") then Duel.Damage(1-tp) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local hand=Duel.GetMatchingGroup(nil,tp,0,LOCATION_HAND,nil)
    if hand:GetCount()>0 then Duel.ConfirmCards(tp,hand) end
    local g=Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_ENA,0,0,3,nil)
    for x in g:Iter() do Duel.PutOnField(x,tp) end
    -- 숫자 선언은 파워(1000 단위). 선언할 때 장에 있는 시그니만(FAQ 1). 내 턴 → 엔드 2번
    local n=Duel.AnnounceNumber(tp,0,30)*1000
    for x in Duel.GetMatchingGroup(Card.IsSigni,tp,LOCATION_SIGNI,0,nil):Iter() do
      local sh=Effect.CreateEffect(e:GetHandler())
      sh:SetType(EFFECT_TYPE_SINGLE)
      sh:SetCode(EFFECT_SHADOW)
      sh:SetValue(function(e2,src) return src~=nil and src:IsSigni() and src:GetPower()==n end)
      sh:SetReset(RESET_PHASE+PHASE_END,2)
      x:GrantEffect(sh)
    end
  end)
  c:RegisterEffect(e2)
end
