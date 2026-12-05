-- WXDi-P10-077 ウェルカム・バック
-- あなたのデッキの上からカードを２枚トラッシュに置く。その後、あなたのトラッシュから《コードラビリンス　ムジカ//メモリア》か《コードアンチ　マドカ//メモリア》か《ツヴァイ＝サンガ//メモリア》か黒のシグニ１枚を対象とし、それを手札に加える。
-- ライフバースト：あなたのトラッシュからシグニ１枚を対象とし、それを手札に加える。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetDescription(aux.Ability(id,0))
  -- 덱에서 놓은 뒤에 대상을 고른다
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,2)
    if g:GetCount()>0 then Duel.SendToTrash(g,REASON_EFFECT) end
    local tc=Duel.SelectTarget(tp,function(x)
      return x:IsSigni() and (x:IsColor(COLOR_BLACK) or x:IsCardName(3342) or x:IsCardName(733) or x:IsCardName(5563))
    end,tp,LOCATION_TRASH,0,1,1,nil):GetFirst()
    if tc then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_LIFEBURST)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,Card.IsSigni,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e2)
end
