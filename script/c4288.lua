-- WX26-P1-018 純燃の記憶　リル
-- 【自】《自分ターン》《ターン１回》：あなたの＜武勇＞のシグニ１体が場に出たとき、以下の２つから１つを選ぶ。①あなたのトラッシュから《ライズアイコン》を持つシグニ１枚を対象とし、それを手札に加える。②対戦相手のパワー8000以下のシグニ１体を対象とし、それをバニッシュする。
-- 【起】《ゲーム１回》オーネスト《赤×0》：対戦相手はルリグデッキからアーツとピースを合計３枚まで公開する。このターンと次のターンの間、対戦相手はこの方法で公開したカードとカード名の異なる、アーツとピースを使用できない。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetCondition(function(e,tp,eg)
    return Duel.GetTurnPlayer()==tp and eg:Filter(function(x) return x:GetControler()==tp and aux.ClassFilter(0,RACE_BUYU)(x) end,nil):GetCount()>0
  end)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(m)
    if m==0 then
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasRiseIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
    else
      Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:GetPower()<=aux.BanishPowerLimit(e,8000) end,tp,0,LOCATION_SZONE,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if not tc then return end
    if e:GetLabel()==0 then
      if tc:IsLocation(LOCATION_TRASH) then Duel.SendToHand(tc,REASON_EFFECT) end
    else
      if tc:IsLocation(LOCATION_SZONE) then Duel.Banish(tc) end
    end
  end)
  c:RegisterEffect(e1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetCountLimit(1,true)
  e2:SetOperation(function(e,tp)
    local g=Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS+TYPE_PIECE) end,1-tp,LOCATION_LDECK,0,nil)
    local names={}
    if g:GetCount()>0 then
      local sg=Duel.SelectCards(1-tp,g,0,math.min(3,g:GetCount()))
      if sg:GetCount()>0 then
        Duel.RevealCards(sg)
        -- FAQ 2: クラフトはカードではないため「この方法で公開したカード」に該当しない
        for x in sg:Iter() do
          if not x:IsType(TYPE_CRAFT) then table.insert(names,x) end
        end
      end
    end
    -- [の間] このターンと次のターンの間、公開したカードとカード名の異なるアーツとピースを使用できない
    local nu=Effect.CreateEffect(e:GetHandler())
    nu:SetType(EFFECT_TYPE_FIELD)
    nu:SetCode(EFFECT_CANNOT_USE)
    nu:SetTargetRange(0,1)
    nu:SetTarget(function(e2,x)
      if not x:IsType(TYPE_ARTS+TYPE_PIECE) then return false end
      if x:IsType(TYPE_CRAFT) then return true end
      for _,rc in ipairs(names) do
        if x:IsSameName(rc) then return false end
      end
      return true
    end)
    nu:SetReset(RESET_PHASE+PHASE_END,2)
    Duel.RegisterEffect(nu,tp)
  end)
  c:RegisterEffect(e2)
end
