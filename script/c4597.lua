-- WXDi-CP02-050 火宮チナツ(温泉)
-- 【出】《無》：ターン終了時まで、このルリグは「【自】《ターン１回》：あなたのシグニ１体が対戦相手のライフクロス１枚をクラッシュしたとき、そのシグニをアップし、ターン終了時まで、そのシグニは能力を失う。」を得る。
-- 【絆出】：あなたのトラッシュから＜ブルアカ＞のカード１枚を対象とし、それを手札に加える。
local s,id=GetID()
local function ba(x) return x:IsClass(0,RACE_BLUEARCHIVE) end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetEnaCost("{C}")
  e1:SetOperation(function(e,tp)
    local h=e:GetHandler()
    if not h:IsLocation(LOCATION_LRIG+LOCATION_ASSIST) then return end
    -- [まで] ターン終了時まで
    local g=Effect.CreateEffect(h)
    g:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    g:SetDescription(aux.Ability(id,0))
    g:SetCode(EVENT_CRUSHED)
    g:SetRange(LOCATION_LRIG+LOCATION_ASSIST)
    g:SetCountLimit(1)
    g:SetCondition(function(e2,tp2,eg,ep)
      local cr=Duel.GetCrusher()
      return ep~=tp2 and cr and cr:IsSigni() and cr:GetControler()==tp2
    end)
    g:SetOperation(function(e2,tp2)
      local cr=Duel.GetCrusher()
      if cr and cr:IsLocation(LOCATION_SZONE) then
        Duel.Up(cr)
        local l=Effect.CreateEffect(e2:GetHandler())
        l:SetType(EFFECT_TYPE_SINGLE)
        l:SetCode(EFFECT_LOSE_ABILITY)
        l:SetReset(RESET_PHASE+PHASE_END)
        cr:RegisterEffect(l)
      end
    end)
    g:SetReset(RESET_PHASE+PHASE_END)
    h:GrantEffect(g)
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetCondition(aux.BondCon())
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,ba,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
