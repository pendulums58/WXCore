-- SPDi43-24 黎明へ飛翔 レイ
-- 【自】：あなたのアタックフェイズ開始時、あなたのアップ状態の青のシグニを２体までダウンし、以下の２つから１つを選ぶ。①この方法でダウンしたシグニ１体につきカードを１枚引く。②この方法でダウンしたシグニ１体につき対戦相手は手札を１枚捨てる。
-- 【起】《ゲーム１回》行こう、てっぺん！《青×0》：次の対戦相手のアタックフェイズ開始時、対戦相手のルリグかシグニ１体を対象とする。このターン、それがアタックしたとき、対戦相手が手札を３枚捨てないかぎり、そのアタックを無効にする。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCondition(function(e,tp) return Duel.GetTurnPlayer()==tp end)
  -- ①이나 ② 하나만(FAQ 1)
  e1:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsSigni() and x:IsUp() and x:IsColor(COLOR_BLUE) end,tp,LOCATION_SIGNI,0,nil)
    local n=0
    for x in Duel.SelectCards(tp,g,0,2):Iter() do
      Duel.Down(x)
      n=n+1
    end
    if Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))==0 then
      if n>0 then Duel.Draw(tp,n) end
    elseif n>0 then aux.Discard(1-tp,n) end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local h=e:GetHandler()
    local done=false
    local t=Effect.CreateEffect(h)
    t:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
    t:SetDescription(aux.Ability(id,1))
    t:SetCode(EVENT_PHASE_START+PHASE_ATTACK)
    t:SetCondition(function(e2,tp2) return not done and Duel.GetTurnPlayer()~=tp2 end)
    t:SetTarget(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
      if chk==0 then return true end
      done=true
      Duel.SelectTarget(tp2,nil,tp2,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SIGNI,1,1,nil)
    end)
    t:SetOperation(function(e2,tp2)
      local tc=Duel.GetFirstTarget()
      if not (tc and tc:IsRelateToEffect(e2)) then return end
      local fid=tc:GetFieldID()
      -- [まで] 「このターン」 그것이 어택할 때마다(FAQ 2)
      local n=Effect.CreateEffect(h)
      n:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      n:SetDescription(aux.Ability(id,1))
      n:SetCode(EVENT_ATTACK)
      n:SetCondition(function(e3,tp3,eg) local a=eg:GetFirst() return a and a:GetFieldID()==fid end)
      n:SetOperation(function(e3,tp3)
        local o=1-tp3
        if Duel.GetMatchingGroup(nil,o,LOCATION_HAND,0,nil):GetCount()>=3 and Duel.SelectYesNo(o) and aux.Discard(o,3)==3 then return end
        Duel.NegateAttack()
      end)
      n:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(n,tp2)
    end)
    Duel.RegisterEffect(t,tp)
  end)
  c:RegisterEffect(e2)
end
