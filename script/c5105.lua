-- WXDi-P03-074 翠美　マーライ
-- 【常】：このシグニは対戦相手のレベル１のシグニの効果によってバニッシュされない。
-- 【出】：あなたのルリグ１体を対象とし、ターン終了時まで、このシグニはそれが持つ色１つを得る。
-- ライフバースト：【エナチャージ１】をする。このターン、次にあなたがシグニによってダメージを受ける場合、代わりにダメージを受けない。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 파워 0 룰 바니시는 막지 못한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_BANISH_IMMUNE)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e,sc,sp) return sp~=e:GetHandlerPlayer() and sc~=nil and sc:IsSigni() and sc:GetLevel()==1 end)
  c:RegisterEffect(e1)
  -- 원래 색은 남는다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,LOCATION_LRIG+LOCATION_ASSIST,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc,h=Duel.GetFirstTarget(),e:GetHandler()
    if not (tc and tc:IsRelateToEffect(e)) or not h:IsLocation(LOCATION_SZONE) then return end
    local cols,opts={},{}
    for i,k in ipairs({COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}) do
      if tc:IsColor(k) then
        cols[#cols+1]=k
        opts[#opts+1]=aux.SysString(4+i)
      end
    end
    if #cols==0 then return end
    local col=#cols>1 and cols[Duel.SelectOption(tp,table.unpack(opts))+1] or cols[1]
    -- [まで] ターン終了時まで
    local e1=Effect.CreateEffect(h)
    e1:SetType(EFFECT_TYPE_SINGLE)
    e1:SetCode(EFFECT_ADD_COLOR)
    e1:SetValue(col)
    e1:SetReset(RESET_PHASE+PHASE_END)
    h:RegisterEffect(e1)
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    -- [の間] 「このターン、次に」 시그니에 의한 대미지만
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_NO_DAMAGE)
    e1:SetValue(aux.DAMAGE.SIGNI)
    e1:SetProperty(EFFECT_FLAG_NEXT_USE)
    e1:SetTargetRange(1,0)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
