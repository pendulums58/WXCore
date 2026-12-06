-- WX24-P1-013 ロストコード・ピルルク
-- 【自】《自分ターン》《ターン１回》：あなたの＜電機＞のシグニ１体が場に出たとき、あなたのトラッシュからそのシグニと共通する色を持つスペル１枚を対象とし、それを手札に加える。
-- 【起】《ゲーム１回》アプリ《青×0》：カードを３枚引き、手札からスペルを好きな枚数捨てる。この方法で捨てたカード１枚につき対戦相手は手札を１枚捨てる。
local s,id=GetID()
local function denki(tp) return function(x) return x:IsSigni() and x:GetControler()==tp and x:IsClass(0,RACE_DENKI) end end
function s.initial_effect(c)
  -- 강제. 대상이 없어도 발동해 이 턴은 끝(FAQ 2)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg) return Duel.GetTurnPlayer()==tp and eg:Filter(denki(tp),nil):GetCount()>0 end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    -- 같이 나왔으면 어느 시그니인지 고른다
    local g=eg:Filter(denki(tp),nil)
    local x=g:GetCount()>1 and Duel.SelectCards(tp,g,1,1):GetFirst() or g:GetFirst()
    local col=x and x:GetColor() or 0
    Duel.SelectTarget(tp,function(y) return y:IsType(TYPE_SPELL) and y:GetColor()&col~=0 end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e1:SetOperation(function(e)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.SendToHand(tc) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    Duel.Draw(tp,3)
    local g=Duel.SelectDiscard(tp,0,99,function(x) return x:IsType(TYPE_SPELL) end)
    local n=g:GetCount()
    if n==0 then return end
    Duel.SendToTrash(g,REASON_EFFECT+REASON_DISCARD)
    aux.Discard(1-tp,n)
  end)
  c:RegisterEffect(e2)
end
