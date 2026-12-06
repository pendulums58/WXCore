-- WXDi-P16-TK01 インビンシブル・ストーリー
-- このピースはあなたの場にルリグが３体いなくても使用できる。
-- 以下の３つから２つまで選ぶ。同じ選択肢を２回選んでもよい。
-- ①《白》を支払ってもよい。そうした場合、【ルリグバリア】１つを得る。
-- ②対戦相手のシグニ１体を対象とし、《赤》を支払ってもよい。そうした場合、それをバニッシュする。
-- ③《青》を支払ってもよい。そうした場合、カードを３枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 루리그가 3체가 아니어도 쓴다(코어). 같은 것을 두 번 고를 수 있다. 먼저 둘을 고르고 위에서부터 처리(FAQ 3·4)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetDeclare(function(e,tp)
    local a=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
    local b=-1
    if Duel.SelectYesNo(tp,e:GetHandler(),aux.Stringid(id,3)) then b=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2)) end
    if b>=0 and b<a then a,b=b,a end
    e:SetLabel(a*4+(b+1))
  end)
  e1:SetOperation(function(e,tp)
    local l=e:GetLabel()
    for _,m in ipairs{l//4,(l%4)-1} do
      if m==0 then
        if Duel.CanPayEna(tp,"{W}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{W}") then Duel.GainBarrier(tp,1,1) end
      elseif m==1 then
        local tc=Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
        if tc and Duel.CanPayEna(tp,"{R}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{R}") then Duel.Banish(tc) end
      elseif m==2 then
        if Duel.CanPayEna(tp,"{U}") and Duel.SelectYesNo(tp) and Duel.PayEna(tp,"{U}") then Duel.Draw(tp,3) end
      end
    end
  end)
  c:RegisterEffect(e1)
end
