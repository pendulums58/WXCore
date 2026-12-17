-- WXK11-076 鳥王の童話　ベイア
-- 【自】《ターン１回》：あなたのシグニが対戦相手のライフクロス１枚をクラッシュしたとき、あなたか対戦相手のデッキの上からカードを３枚トラッシュに置く。
-- 【出】：あなたの黒のシグニ１体を対象とし、ターン終了時まで、それのパワーを＋3000する。
local s,id=GetID()
function s.initial_effect(c)
  -- 라이프 버스트와 같이 트리거하면 턴 플레이어 쪽이 먼저(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_CRUSHED)
  e1:SetRange(LOCATION_SZONE)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg,ep)
    local x=Duel.GetCrusher()
    return ep~=tp and x and x:IsSigni() and x:GetControler()==tp
  end)
  e1:SetOperation(function(e,tp)
    local p=Duel.SelectOption(tp,aux.STR.YOU,aux.STR.OPPONENT)==0 and tp or 1-tp
    Duel.SendToTrash(Duel.GetDecktopGroup(p,3),REASON_EFFECT)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:IsColor(COLOR_BLACK) end,tp,LOCATION_SZONE,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then aux.AddPower(e,tc,3000) end
  end)
  c:RegisterEffect(e2)
end
