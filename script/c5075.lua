-- WXDi-P03-031 マドカ／／アレンジ
-- 【出】：あなたのエナゾーンにあるカードが持つ色が合計３種類以上ある場合、対戦相手のシグニ１体を対象とし、それをダウンする。
-- 【出】：あなたのトラッシュにカードが１５枚以上ある場合、対戦相手のシグニ１体を対象とし、それをダウンする。
local s,id=GetID()
function s.initial_effect(c)
  -- 2색 카드는 2종류, 무색(《サーバント ＃》)은 세지 않는다(FAQ 1·2)
  local conds={
    function(tp)
      local col,n=0,0
      for x in Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil):Iter() do col=col|x:GetColor() end
      for _,k in ipairs({COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK}) do if col&k~=0 then n=n+1 end end
      return n>=3
    end,
    function(tp) return Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil):GetCount()>=15 end,
  }
  for i,f in ipairs(conds) do
    local e1=Effect.CreateEffect(c)
    e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
    e1:SetDescription(aux.Ability(id,i-1))
    e1:SetCode(EVENT_ON_PLAY)
    e1:SetCondition(function(e,tp) return f(tp) end)
    e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      Duel.SelectTarget(tp,Card.IsSigni,tp,0,LOCATION_SZONE,1,1,nil)
    end)
    e1:SetOperation(function(e,tp)
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsRelateToEffect(e) then Duel.Down(tc) end
    end)
    c:RegisterEffect(e1)
  end
end
