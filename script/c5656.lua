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
    -- [の間] このターン. 1·2장째는 이 턴 처음부터 체크 존에 놓인 순서(사용자 결정 2026-12-14). 한 번에 여러 장이어도 카드마다
    local g=Effect.CreateEffect(e:GetHandler())
    g:SetType(EFFECT_TYPE_FIELD)
    g:SetCode(EFFECT_GRANT_LIFEBURST)
    g:SetTargetRange(1,0)
    g:SetValue(1)
    g:SetTarget(function(e2,x) local n=x:GetCheckOrder() return n>=1 and n<=2 end)
    g:SetLabelObject(lb)
    g:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(g,tp)
  end)
  c:RegisterEffect(e1)
end
