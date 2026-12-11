-- WXDi-D07-017 コードアクセル　ガルウィング
-- 【チーム】＜デウス・エクス・マキナ＞
-- 【チーム自】：あなたのアタックフェイズ開始時、対戦相手のエナゾーンにカードが２枚以上ありこのターンにあなたがカードを１枚以上捨てていた場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
-- 【起】《赤》《赤》《無》：ターン終了時まで、このシグニは【ダブルクラッシュ】を得る。
local s,id=GetID()
s.team="デウス・エクス・マキナ"
function s.initial_effect(c)
  -- 조건은 처리할 때 본다(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SIGNI)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.IsTeam(tp,s.team) end)
  e1:SetOperation(function(e,tp)
    local o=1-tp
    local ena=Duel.GetMatchingGroup(nil,o,LOCATION_ENA,0,nil)
    if ena:GetCount()<2 or Duel.GetDiscardedCount(tp)==0 then return end
    Duel.SendToTrash(Duel.SelectCards(o,ena,1,1),REASON_EFFECT)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_SIGNI)
  e2:SetEnaCost("{R}{R}{C}")
  e2:SetOperation(function(e)
    local h=e:GetHandler()
    if h:IsLocation(LOCATION_SIGNI) then aux.GrantKeyword(e,h,EFFECT_DOUBLE_CRUSH) end  -- [まで] ターン終了時まで
  end)
  c:RegisterEffect(e2)
end
