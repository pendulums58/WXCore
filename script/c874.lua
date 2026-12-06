-- WXDi-P08-071 羅踊植　ハイビス
-- 【常】：このシグニのパワーはあなたのエナゾーンにあるカードが持つ色の種類１つにつき＋1000される。（無色は色に含まれない）
-- 【常】《相手ターン》：あなたのエナゾーンにあるカードが持つ色が合計３種類以上あるかぎり、このシグニは【シャドウ（レベル２以下のシグニ）】を得る。
-- ライフバースト：【エナチャージ１】をする。このターン、次にあなたがシグニによってダメージを受ける場合、代わりにダメージを受けない。
local s,id=GetID()
function s.initial_effect(c)
  local kinds=function(p) return s.ColorKinds(Duel.GetMatchingGroup(nil,p,LOCATION_ENA,0,nil)) end
  -- [の間] 【常】 【マルチエナ】는 색을 바꾸지 않는다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_UPDATE_POWER)
  e1:SetRange(LOCATION_SZONE)
  e1:SetValue(function(e) return 1000*kinds(e:GetHandlerPlayer()) end)
  c:RegisterEffect(e1)
  -- [の間] 【常】 레벨 2 이하 시그니의 라이프 버스트도(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EFFECT_SHADOW)
  e2:SetRange(LOCATION_SZONE)
  e2:SetCondition(function(e) local p=e:GetHandlerPlayer() return Duel.GetTurnPlayer()~=p and kinds(p)>=3 end)
  e2:SetValue(function(e,x) return x and x:IsType(TYPE_SIGNI) and x:GetLevel()<=2 end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_LIFEBURST)
  e3:SetOperation(function(e,tp)
    Duel.EnaCharge(tp,1)
    -- [の間] このターン. 시그니에게서 받는 다음 한 번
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
-- 묶음의 카드가 가진 색의 종류 수(무색은 세지 않는다)
function s.ColorKinds(g)
  local bits=0
  for x in g:Iter() do bits=bits|x:GetColor() end
  local n=0
  for _,col in ipairs{COLOR_WHITE,COLOR_RED,COLOR_BLUE,COLOR_GREEN,COLOR_BLACK} do if bits&col~=0 then n=n+1 end end
  return n
end
