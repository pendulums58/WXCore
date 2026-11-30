-- WXK11-063 希望の蒼天　マツユキ
-- 【常】：このシグニのパワーはあなたのエナゾーンにあるカードが持つ白、赤、緑、黒の色１種類につき＋1000される。
-- 【自】：対戦相手のターン終了時、カードを１枚引く。あなたのエナゾーンにあるカードが持つ色が合計３種類以上ある場合、追加で対戦相手は手札を１枚捨てる。
-- ライフバースト：【エナチャージ１】
local s,id=GetID()
-- 내 에나 존 카드의 색 비트. 【マルチエナ】는 색이 아니고, 에나 존에서는 「すべての色を得る」도 없다(FAQ 2)
function s.ena_colors(tp)
  local bits=0
  for x in Duel.GetMatchingGroup(nil,tp,LOCATION_ENA,0,nil):Iter() do bits=bits|x:GetColor() end
  return bits
end
function s.count(bits,cols)
  local n=0
  for _,col in ipairs(cols) do if bits&col~=0 then n=n+1 end end
  return n
end
function s.initial_effect(c)
  -- [の間] 【常】 《青》는 세지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e) return 1000*s.count(s.ena_colors(e:GetHandlerPlayer()),{COLOR_WHITE,COLOR_RED,COLOR_GREEN,COLOR_BLACK}) end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_TURN_END)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e,tp) return Duel.GetTurnPlayer()~=tp end)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,1)
    if s.count(s.ena_colors(tp),{COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK})>=3 then aux.Discard(1-tp,1) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(aux.EnaChargeOp(1))
  c:RegisterEffect(e3)
end
