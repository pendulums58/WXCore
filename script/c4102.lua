-- WX25-P3-032 虚幸の冥者　ハナレ
-- 【自】《自分ターン》《ターン２回》：あなたの＜毒牙＞のシグニの効果によって対戦相手のシグニ１体のパワーが減ったとき、以下の２つから１つを選ぶ。①対戦相手は手札を１枚捨てる。②対戦相手のエナゾーンにカードが２枚以上ある場合、対戦相手は自分のエナゾーンからカード１枚を選びトラッシュに置く。
-- 【起】《ゲーム１回》ルミナス《黒×0》：このターン、次にアタックによって対戦相手のライフクロスの一番上のカードがクラッシュされる場合、チェックゾーンに置かれる代わりにトラッシュに置かれる。そのカードのライフバーストは発動しない。
local s,id=GetID()
function s.initial_effect(c)
  -- 여러 체가 줄면 그 수만큼 트리거(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_POWER_DOWN)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(2)
  e1:SetCondition(function(e,tp,eg,ep,ev,re,r,rp)
    if Duel.GetTurnPlayer()~=tp or rp~=tp or not re then return false end
    local src=re:GetHandler()
    return src and src:IsSigni() and src:IsClass(0,RACE_DOKUGA) and eg:Filter(function(x) return x:GetControler()~=tp end,nil):GetCount()>0
  end)
  e1:SetOperation(function(e,tp)
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then aux.Discard(1-tp,1) return end
    local ena=Duel.GetMatchingGroup(nil,tp,0,LOCATION_ENA,nil)
    if ena:GetCount()>=2 then Duel.SendToTrash(Duel.SelectCards(1-tp,ena,1,1),REASON_EFFECT) end
  end)
  c:RegisterEffect(e1)
  -- 【ダブルクラッシュ】면 맨 위 1장만(FAQ 2). 【ランサー】의 크러시는 아니다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    -- [の間] 「このターン、次に」
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CRUSH_TO_TRASH)
    e1:SetProperty(EFFECT_FLAG_NEXT_USE)
    e1:SetTargetRange(0,1)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e2)
end
