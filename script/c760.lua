-- WXDi-P09-039 紅将姫　リル//メモリア
-- 【自】：あなたのアタックフェイズ開始時、このターンにあなたが《コインアイコン》を合計１枚以上支払っていた場合、対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【出】《赤》《無》：あなたのトラッシュから《ライズアイコン》を持つシグニ１枚を対象とし、それを場に出す。
-- 【起】《コインアイコン》：対戦相手は自分のルリグデッキからカードを１枚公開する。
local s,id=GetID()
function s.initial_effect(c)
  -- 다른 능력으로 낸 코인도 센다(FAQ 3)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp and Duel.GetCoinsPaid(tp)>=1 end)
  e1:SetTarget(aux.BanishPowerTarget(8000))
  e1:SetOperation(aux.BanishOp)
  c:RegisterEffect(e1)
  -- 이 시그니 위에 라이즈해도 된다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{R}{C}")
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasRiseIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
  -- 고르는 것은 상대(FAQ 1). 크래프트는 고를 수 없다(WXDi-P09-TK01A FAQ 1)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_SZONE)
  e3:SetCoinCost(1)
  e3:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return not x:IsType(TYPE_CRAFT) end,tp,0,LOCATION_LDECK,nil)
    if g:GetCount()>0 then Duel.RevealCards(Duel.SelectCards(1-tp,g,1,1)) end
  end)
  c:RegisterEffect(e3)
end
