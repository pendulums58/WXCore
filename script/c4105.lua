-- WX25-P3-036 真・遊月・参
-- 【グロウ】赤かつ緑のルリグ
-- 【自】：あなたのアタックフェイズ開始時、あなたの場に＜龍獣＞のシグニがある場合、以下の２つから１つを選ぶ。①あなたのライフクロス１枚をクラッシュする。そうした場合、対戦相手のライフクロス１枚をクラッシュする。その対戦相手のカードのライフバーストは発動しない。②【エナチャージ１】
-- 【起】《ゲーム１回》バーニング　ルリグデッキからアーツ１枚をルリグトラッシュに置く：あなたのデッキをシャッフルし一番上のカードをライフクロスに加える。
local s,id=GetID()
local function red_green(x) return x and x:IsColor(COLOR_RED) and x:IsColor(COLOR_GREEN) end
function s.initial_effect(c)
  -- 【グロウ】 조건: 지금 센터 루리그가 赤かつ緑
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_SINGLE)
  e0:SetDescription(aux.Ability(id,0))
  e0:SetCode(EFFECT_GROW_PROC)
  e0:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return red_green(Duel.GetMatchingGroup(nil,tp,LOCATION_LRIG,0,nil):GetFirst()) end
  end)
  c:RegisterEffect(e0)
  -- 내 라이프의 라이프 버스트는 발동한다(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,1))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp)
    return Duel.GetTurnPlayer()==tp and Duel.GetMatchingGroup(aux.ClassFilter(0,RACE_RYUJU),tp,LOCATION_SIGNI,0,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==1 then Duel.EnaCharge(tp,1) return end
    local g=Duel.Crush(tp,1)
    if g and g:GetCount()>0 then Duel.Crush(1-tp,1,false,true) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,2))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetCost(function(e,tp,eg,ep,ev,re,r,rp,chk)
    local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LDECK,0,nil)
    if chk==0 then return g:GetCount()>0 end
    Duel.SendToLrigTrash(Duel.SelectCards(tp,g,1,1),REASON_COST)
  end)
  e2:SetOperation(function(e,tp)
    aux.ShuffleDeck(tp)
    local top=Duel.GetDecktopGroup(tp,1)
    if top:GetCount()>0 then Duel.SendToLife(top,REASON_EFFECT) end
  end)
  c:RegisterEffect(e2)
end
