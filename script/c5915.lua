-- WXDi-P15-053 羅菌姫　ナナシ//THE DOOR
-- 【自】：あなたのアタックフェイズ開始時、【エナチャージ１】をする。このターンにあなたが《コインアイコン》を合計１枚以上支払っていた場合、追加で【エナチャージ１】をする。
-- 【起】《コインアイコン》：次の対戦相手のターン終了時まで、このシグニは【シャドウ（レベル３以上）】を得る。（このシグニは対戦相手のレベル３以上のルリグとレベル３以上のシグニによって対象にされない）
-- 【起】《ターン１回》《緑》《コインアイコン》《コインアイコン》：あなたのトラッシュにあるすべてのカードをデッキに加えてシャッフルする。
local s,id=GetID()
s.tou=aux.ClassFilter(SYS_TOUSOUHA,0)  -- ＜闘争派＞のシグニ
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  e1:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    if Duel.GetCoinsPaid(tp)>=1 then Duel.EnaCharge(tp,1) end
  end)
  c:RegisterEffect(e1)
  -- 레벨 3 이상 시그니의 라이프 버스트에도 대상이 되지 않는다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_SZONE)
  e2:SetCoinCost(1)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_SZONE) then return end
    -- [まで] 다음 상대 턴 종료 시까지
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_SHADOW)
    e1:SetValue(function(e2,x) return x~=nil and x:GetLevel()>=3 end)
    e1:SetReset(RESET_PHASE+PHASE_END,Duel.GetTurnPlayer()==tp and 2 or 1)
    h:GrantEffect(e1)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCountLimit(1)
  e3:SetEnaCost("{G}")
  e3:SetCoinCost(2)
  e3:SetOperation(function(e,tp) Duel.SendToDeckShuffle(Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil),tp) end)
  c:RegisterEffect(e3)
end
