-- WXEX2-62 羅星　サンスポット
-- 【自】：このシグニがアタックしたとき、あなたのデッキの上からカードを２枚トラッシュに置く。その後、この方法でトラッシュに置かれたシグニのレベルの合計が７の場合、対戦相手のライフクロス１枚をクラッシュする。７以上の場合、対戦相手のパワー7000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【出】《赤》：あなたのデッキからレベル１の＜宇宙＞のシグニ１枚を探して公開し手札に加え、デッキをシャッフルする。
-- ライフバースト：カードを１枚引く。
local s,id=GetID()
function s.initial_effect(c)
  -- 합계가 7이면 둘 다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ATTACK)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetDecktopGroup(tp,2)
    if g:GetCount()==0 then return end
    Duel.SendToTrash(g,REASON_EFFECT)
    local sum=0
    for x in g:Iter() do if x:IsSigni() and x:IsLocation(LOCATION_TRASH) then sum=sum+x:GetLevel() end end
    if sum==7 then Duel.Crush(1-tp,1) end
    if sum>=7 then
      local m=aux.BanishPowerLimit(e,7000)  -- 《羅石　オリハルティア》면 15000
      local tc=Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=m end,tp,0,LOCATION_SZONE,1,1,nil):GetFirst()
      if tc then Duel.Banish(tc) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_O)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{R}")
  e2:SetOperation(function(e,tp)
    aux.SearchToHand(tp,function(x) return aux.ClassFilter(0,RACE_UCHU)(x) and x:GetLevel()==1 end,1)
  end)
  c:RegisterEffect(e2)
  local e9=Effect.CreateEffect(c)
  e9:SetType(EFFECT_TYPE_LIFEBURST)
  e9:SetOperation(function(e,tp) Duel.Draw(tp,1) end)
  c:RegisterEffect(e9)
end
