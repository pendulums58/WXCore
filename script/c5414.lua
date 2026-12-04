-- WXDi-P08-008 エルドラ×マークν
-- 【常】：あなたのライフクロスとチェックゾーンにある【ライフバースト】を持たないカードは【ライフバースト】「どちらか１つを選ぶ。①カードを１枚引く。②【エナチャージ１】」を得る。
-- 【出】：対戦相手のライフクロスの一番上を公開する。あなたはそのカードと対戦相手のデッキの一番上のカードを入れ替えてもよい。
-- 【起】《ゲーム１回》《青×0》：あなたのライフクロス１枚をクラッシュする。そうした場合、あなたのデッキをシャッフルし一番上のカードをライフクロスに加える。
local s,id=GetID()
function s.initial_effect(c)
  -- [の間] 【常】 크러시되어 체크 존에 있을 때 얻는다
  local lb=Effect.CreateEffect(c)
  lb:SetType(EFFECT_TYPE_LIFEBURST)
  lb:SetDescription(aux.Stringid(id,0))
  lb:SetDeclare(function(e,tp) e:SetLabel(Duel.SelectOption(tp,aux.Stringid(id,1),aux.Stringid(id,2))) end)
  lb:SetOperation(function(e,tp) if e:GetLabel()==0 then Duel.Draw(tp,1) else Duel.EnaCharge(tp,1) end end)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_GRANT_LIFEBURST)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(1,0)
  e1:SetLabelObject(lb)
  c:RegisterEffect(e1)
  -- 옮긴 뒤 둘 다 뒷면(FAQ 1). 한쪽이 없으면 바꾸지 않는다(FAQ 2)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetOperation(function(e,tp)
    local life=Duel.GetLifetopGroup(1-tp,1):GetFirst()
    if not life then return end
    Duel.RevealCards(Group.CreateGroup(life))
    local top=Duel.GetDecktopGroup(1-tp,1):GetFirst()
    if not top or not Duel.SelectYesNo(tp) then return end
    Duel.SendToDeckPosition(life,1)
    Duel.SendToLife(top,REASON_EFFECT)
  end)
  c:RegisterEffect(e2)
  -- 크러시한 카드의 라이프 버스트는 다 처리한 뒤(FAQ 3)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetOperation(function(e,tp)
    if Duel.Crush(tp,1):GetCount()==0 then return end
    aux.ShuffleDeck(tp)
    local top=Duel.GetDecktopGroup(tp,1)
    if top:GetCount()>0 then Duel.SendToLife(top,REASON_EFFECT) end
  end)
  c:RegisterEffect(e3)
end
