-- WXDi-P12-036 エルドラ！オンステージ！
-- 【出】：このターン、１枚目と２枚目にあなたのチェックゾーンに置かれたライフクロスは【ライフバースト】「どちらか１つを選ぶ。①対戦相手のシグニ１体を対象とし、それをダウンする。②カードを２枚引く。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp)
    -- 원래 라이프 버스트가 있어도 따로 발동한다(FAQ 1)
    local lb=Effect.CreateEffect(e:GetHandler())
    lb:SetType(EFFECT_TYPE_LIFEBURST)
    lb:SetDescription(aux.Ability(id,0))
    lb:SetOperation(function(e2,p)
      if Duel.SelectOption(p,aux.Stringid(id,0),aux.Stringid(id,1))==1 then
        Duel.Draw(p,2)
        return
      end
      local tc=Duel.SelectTarget(p,Card.IsSigni,p,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.Down(tc) end
    end)
    -- [の間] このターン. 1·2장째: 이 턴에 크러시된 내 라이프 장수로 센다(한 번에 3장 이상 크러시되면 그 셋째부터는 얻지 못하는 근사)
    local base=Duel.GetCrushedCount(tp)
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD)
    g:SetCode(EFFECT_GRANT_LIFEBURST)
    g:SetTargetRange(1,0)
    g:SetValue(1)
    g:SetCondition(function() return Duel.GetCrushedCount(tp)-base<=2 end)
    g:SetLabelObject(lb)
    g:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(g,tp)
  end)
  c:RegisterEffect(e1)
end
